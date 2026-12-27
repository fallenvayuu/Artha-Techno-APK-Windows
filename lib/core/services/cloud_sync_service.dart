import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:drift/drift.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../constants/app_constants.dart';
import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../utils/formatters.dart';
import '../utils/platform_info.dart';
import '../../firebase_options.dart';
import 'firestore_rest_client.dart';
import 'native_alarm_service.dart';
import 'notification_service.dart';

/// Status sinkronisasi cloud real-time.
class CloudSyncStatus {
  const CloudSyncStatus({
    this.available = false,
    this.syncing = false,
    this.lastSyncedAt,
    this.message = 'Belum terhubung ke cloud',
  });

  final bool available;
  final bool syncing;
  final DateTime? lastSyncedAt;
  final String message;

  CloudSyncStatus copyWith({
    bool? available,
    bool? syncing,
    DateTime? lastSyncedAt,
    String? message,
  }) {
    return CloudSyncStatus(
      available: available ?? this.available,
      syncing: syncing ?? this.syncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      message: message ?? this.message,
    );
  }
}

final cloudSyncStatusProvider =
    StateNotifierProvider<CloudSyncStatusNotifier, CloudSyncStatus>((ref) {
  return CloudSyncStatusNotifier();
});

class CloudSyncStatusNotifier extends StateNotifier<CloudSyncStatus> {
  CloudSyncStatusNotifier() : super(const CloudSyncStatus());

  void update(CloudSyncStatus next) {
    if (mounted) state = next;
  }
}

typedef SyncRefreshCallback = void Function();

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  final service = CloudSyncService(ref);
  ref.onDispose(service.dispose);
  return service;
});

/// Layanan sinkronisasi dua arah **Firebase Firestore <-> Drift SQLite**
/// (tetap memakai database Firebase `aplikasi-artha-techno` & koleksi `users` lama!).
///
/// Koleksi aktif:
/// - `users` (dipertahankan dari versi sebelumnya)
/// - `service_orders` (seluruh proses servis & jadwal alarm sinkron ke 2 HP)
/// - `service_logs` (riwayat perubahan status)
/// - `deleted_service_orders` (tombstone hapus oleh Admin)
class CloudSyncService {
  CloudSyncService(this._ref);
  final Ref _ref;

  static const String _prefDeviceId = 'cloud_sync_device_id';
  static const String _prefLegacyCleanupDone = 'legacy_stock_cleanup_done_v1';
  static const String _prefLastNotifiedLogMs =
      'cloud_sync_last_notified_service_log_ms_v1';

  // Koleksi aktif
  static const String _colUsers = 'users';
  static const String _colOrders = 'service_orders';
  static const String _colLogs = 'service_logs';
  static const String _colDeletedOrders = 'deleted_service_orders';
  static const String _colCounters = 'service_counters';

  // Koleksi lama (stok barang & foto) yang hanya dibersihkan jika Admin menekan tombol bersih.
  static const List<String> _legacyCollections = [
    'items',
    'item_photos',
    'deleted_items',
    'serial_numbers',
    'stock_transactions',
  ];

  bool _firebaseReady = false;
  bool _started = false;
  bool _syncInFlight = false;
  bool _finalizeInFlight = false;
  String _deviceId = '';
  int _lastNotifiedLogMs = 0;
  SyncRefreshCallback? _onDataChanged;

  final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>> _subs =
      [];
  final Set<String> _deletedUuidsCache = {};
  Timer? _windowsPollTimer;
  FirestoreRestClient? _restClient;

  bool get _useRestMode => PlatformInfo.isWindows;
  static const Duration _windowsPollInterval = Duration(seconds: 8);

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  AppDatabase get _db => _ref.read(appDatabaseProvider);

  bool get isReady => _firebaseReady;

  FirestoreRestClient _ensureRestClient() {
    return _restClient ??= FirestoreRestClient(
      projectId: DefaultFirebaseOptions.windows.projectId,
      apiKey: DefaultFirebaseOptions.windows.apiKey,
    );
  }

  Future<void> initializeFirebase() async {
    if (kIsWeb || PlatformInfo.isFlutterTest) return;
    if (!PlatformInfo.isAndroid && !PlatformInfo.isWindows) return;
    if (_firebaseReady) return;
    try {
      if (_useRestMode) {
        // Windows memakai endpoint resmi Cloud Firestore REST API v1
        // (SLA produksi Google Cloud, tanpa risiko crash C++ desktop SDK).
        // Database lokal Drift/SQLite tetap menjadi penyimpanan utama offline-first.
        final healthy = await _ensureRestClient().checkHealth();
        if (!healthy) {
          _setStatus(
            const CloudSyncStatus(
              available: false,
              syncing: false,
              message: 'Mode offline (Firestore REST belum terjangkau)',
            ),
          );
          return;
        }
        _firebaseReady = true;
        _setStatus(
          const CloudSyncStatus(
            available: true,
            syncing: false,
            message: 'Terhubung ke Firestore REST v1 (Produksi)',
          ),
        );
        return;
      }

      await Firebase.initializeApp();
      _firestore.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      _firebaseReady = true;
      _setStatus(
        const CloudSyncStatus(
          available: true,
          syncing: false,
          message: 'Terhubung ke Firebase Cloud',
        ),
      );
    } catch (e) {
      debugPrint('Firebase init skipped/failed: $e');
      _setStatus(
        const CloudSyncStatus(
          available: false,
          syncing: false,
          message: 'Mode offline (Firebase belum aktif)',
        ),
      );
    }
  }

  /// Memulai sinkronisasi real-time agar servisan yang diinput langsung muncul di HP & PC.
  Future<void> start({
    required SyncRefreshCallback onDataChanged,
  }) async {
    _onDataChanged = onDataChanged;

    if (!_firebaseReady) {
      await initializeFirebase();
    }
    if (_started) return;

    _deviceId = await _ensureDeviceId();
    final prefs = await SharedPreferences.getInstance();

    final savedLast = prefs.getInt(_prefLastNotifiedLogMs);
    if (savedLast == null) {
      _lastNotifiedLogMs = DateTime.now().millisecondsSinceEpoch;
      await prefs.setInt(_prefLastNotifiedLogMs, _lastNotifiedLogMs);
    } else {
      _lastNotifiedLogMs = savedLast;
    }

    if (_useRestMode) {
      _started = true;
      unawaited(syncNow(pushAllLocal: true));
      _windowsPollTimer?.cancel();
      // Polling ringan setiap 8 detik (read-only) untuk menerima update dari HP.
      _windowsPollTimer = Timer.periodic(_windowsPollInterval, (_) {
        unawaited(syncNow(pushAllLocal: false));
      });
      return;
    }

    if (!_firebaseReady) return;
    _started = true;
    _attachListeners();
    unawaited(syncNow());
    // Pembersihan koleksi stok lama hanya dijalankan di Android agar PC tidak
    // memodifikasi koleksi di luar data servis aktif.
    if (PlatformInfo.isAndroid) {
      unawaited(_runLegacyStockCleanupOnce());
    }
  }

  /// Membersihkan koleksi stok & foto lama di Firebase secara otomatis satu kali
  /// tanpa menghapus database Firebase, koleksi `users`, maupun data servis baru.
  Future<void> _runLegacyStockCleanupOnce() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_prefLegacyCleanupDone) ?? false) return;
      await cleanupLegacyStockCollections();
      await prefs.setBool(_prefLegacyCleanupDone, true);
    } catch (e) {
      debugPrint('Auto legacy stock cleanup skipped: $e');
    }
  }

  void _attachListeners() {
    // 1. Pengguna (Admin & Karyawan)
    _subs.add(
      _firestore.collection(_colUsers).snapshots().listen(
        (snap) async {
          for (final change in snap.docChanges) {
            if (change.type == DocumentChangeType.removed) continue;
            final data = change.doc.data();
            if (data == null) continue;
            await _applyRemoteUser(data);
          }
          _notifyChangedSafe();
        },
        onError: (e) => debugPrint('User listener error: $e'),
      ),
    );

    // 2. Tombstone hapus servis oleh Admin
    _subs.add(
      _firestore.collection(_colDeletedOrders).snapshots().listen(
        (snap) async {
          var changed = false;
          for (final change in snap.docChanges) {
            final uuid = change.doc.id;
            if (change.type == DocumentChangeType.removed) {
              _deletedUuidsCache.remove(uuid);
              continue;
            }
            _deletedUuidsCache.add(uuid);
            await _ref.read(serviceDaoProvider).deleteOrderByUuid(uuid);
            changed = true;
          }
          if (changed) {
            await _resyncAlarms();
            _notifyChangedSafe();
          }
        },
        onError: (e) => debugPrint('Deleted orders listener error: $e'),
      ),
    );

    // 3. Data servis & alarm real-time
    _subs.add(
      _firestore.collection(_colOrders).snapshots().listen(
        (snap) async {
          var changed = false;
          for (final change in snap.docChanges) {
            final data = change.doc.data();
            if (change.type == DocumentChangeType.removed) {
              await _ref
                  .read(serviceDaoProvider)
                  .deleteOrderByUuid(change.doc.id);
              changed = true;
              continue;
            }
            if (data == null) continue;
            final uuid = (data['syncUuid'] ?? change.doc.id).toString();
            if (_deletedUuidsCache.contains(uuid)) continue;
            final updated = await _applyRemoteOrder(uuid, data);
            if (updated) changed = true;
          }
          if (changed) {
            await _resyncAlarms();
            _notifyChangedSafe();
            _setStatus(
              CloudSyncStatus(
                available: true,
                syncing: false,
                lastSyncedAt: DateTime.now(),
                message: 'Tersinkron real-time dengan cloud',
              ),
            );
          }
        },
        onError: (e) => debugPrint('Orders listener error: $e'),
      ),
    );

    // 4. Riwayat status (memicu notifikasi pop-up instan di HP lain!)
    _subs.add(
      _firestore.collection(_colLogs).snapshots().listen(
        (snap) async {
          var maxSeenMs = _lastNotifiedLogMs;
          for (final change in snap.docChanges) {
            if (change.type != DocumentChangeType.added) continue;
            final data = change.doc.data();
            if (data == null) continue;
            final uuid = (data['syncUuid'] ?? change.doc.id).toString();
            await _applyRemoteLog(uuid, data);

            final createdMs = _asInt(data['createdAtMs']);
            final originDevice = (data['deviceId'] ?? '').toString();
            final orderUuid = (data['serviceOrderUuid'] ?? '').toString();

            if (createdMs > maxSeenMs) maxSeenMs = createdMs;

            // Tampilkan pop-up instan bila perubahan berasal dari HP lain dan masih baru!
            final isFromOtherDevice =
                originDevice.isNotEmpty && originDevice != _deviceId;
            if (isFromOtherDevice &&
                createdMs > _lastNotifiedLogMs &&
                !_deletedUuidsCache.contains(orderUuid)) {
              await _notifyRemoteLogEvent(data);
            }
          }
          if (maxSeenMs > _lastNotifiedLogMs) {
            _lastNotifiedLogMs = maxSeenMs;
            final prefs = await SharedPreferences.getInstance();
            await prefs.setInt(_prefLastNotifiedLogMs, _lastNotifiedLogMs);
          }
          _notifyChangedSafe();
        },
        onError: (e) => debugPrint('Logs listener error: $e'),
      ),
    );
  }

  /// Tarik tombstone hapus & seluruh data terbaru, lalu unggah data lokal bila diminta.
  Future<void> syncNow({bool pushAllLocal = true}) async {
    if (_syncInFlight) return;
    if (!_firebaseReady) {
      await initializeFirebase();
      if (!_firebaseReady) return;
    }

    _syncInFlight = true;
    if (pushAllLocal) {
      _setStatus(
        const CloudSyncStatus(
          available: true,
          syncing: true,
          message: 'Menyinkronkan data servis...',
        ),
      );
    }

    try {
      final dao = _ref.read(serviceDaoProvider);
      var anyRemoteChange = false;

      if (_useRestMode) {
        final rest = _ensureRestClient();

        // 1. Tombstone hapus
        final deletedDocs = await rest.listDocuments(_colDeletedOrders);
        for (final doc in deletedDocs) {
          if (_deletedUuidsCache.add(doc.id)) anyRemoteChange = true;
          await dao.deleteOrderByUuid(doc.id);
        }

        // 2. Pengguna
        final userDocs = await rest.listDocuments(_colUsers);
        for (final doc in userDocs) {
          await _applyRemoteUser(doc.data);
        }

        // 3. Service orders
        final orderDocs = await rest.listDocuments(_colOrders);
        for (final doc in orderDocs) {
          if (_deletedUuidsCache.contains(doc.id)) continue;
          final changed = await _applyRemoteOrder(doc.id, doc.data);
          if (changed) anyRemoteChange = true;
        }

        // 4. Service logs
        final logDocs = await rest.listDocuments(_colLogs);
        for (final doc in logDocs) {
          await _applyRemoteLog(doc.id, doc.data);
        }
      } else {
        // 1. Cek tombstone hapus terlebih dahulu agar data terhapus tidak muncul lagi.
        final deletedSnap = await _firestore.collection(_colDeletedOrders).get();
        for (final doc in deletedSnap.docs) {
          _deletedUuidsCache.add(doc.id);
          await dao.deleteOrderByUuid(doc.id);
        }

        // 2. Tarik seluruh pengguna cloud -> lokal.
        final usersSnap = await _firestore.collection(_colUsers).get();
        for (final doc in usersSnap.docs) {
          await _applyRemoteUser(doc.data());
        }

        // 3. Tarik seluruh service_orders cloud -> lokal.
        final ordersSnap = await _firestore.collection(_colOrders).get();
        for (final doc in ordersSnap.docs) {
          if (_deletedUuidsCache.contains(doc.id)) continue;
          final changed = await _applyRemoteOrder(doc.id, doc.data());
          if (changed) anyRemoteChange = true;
        }

        // 4. Tarik seluruh service_logs cloud -> lokal.
        final logsSnap = await _firestore.collection(_colLogs).get();
        for (final doc in logsSnap.docs) {
          await _applyRemoteLog(doc.id, doc.data());
        }
      }

      // 4b. Finalisasi otomatis order berkode sementara (`LPTP-TMP-XXXX`) menjadi nomor urut!
      final finalizedAny = await finalizeProvisionalOrders();
      if (finalizedAny) anyRemoteChange = true;

      // 5. Dorong seluruh pengguna lokal & service_orders (pada startup/manual sync).
      if (pushAllLocal) {
        final localUsers = await _db.select(_db.users).get();
        for (final u in localUsers) {
          await pushUser(u);
        }

        final localOrders = await dao.getAllOrders();
        for (final o in localOrders) {
          if (_deletedUuidsCache.contains(o.syncUuid)) {
            await dao.deleteOrderByUuid(o.syncUuid);
            continue;
          }
          // Jangan pernah mendorong kode sementara secara langsung (ditangani transaksi).
          if (AppFormatters.isProvisionalServiceCode(o.serviceCode)) continue;
          await pushOrder(o);
        }

        final localLogs = await dao.getAllLogs();
        for (final l in localLogs) {
          if (_deletedUuidsCache.contains(l.serviceOrderUuid)) continue;
          if (AppFormatters.isProvisionalServiceCode(l.serviceCode)) continue;
          await pushLog(l);
        }
      }

      if (anyRemoteChange || pushAllLocal) {
        await _resyncAlarms();
        _notifyChangedSafe();
      }

      _setStatus(
        CloudSyncStatus(
          available: true,
          syncing: false,
          lastSyncedAt: DateTime.now(),
          message: _useRestMode
              ? 'Tersinkron via Firestore REST v1 (Produksi)'
              : 'Tersinkron real-time dengan cloud',
        ),
      );
    } catch (e) {
      debugPrint('syncNow error: $e');
      _setStatus(
        const CloudSyncStatus(
          available: true,
          syncing: false,
          message: 'Gagal sinkron sementara (mode offline aktif)',
        ),
      );
    } finally {
      _syncInFlight = false;
    }
  }

  /// Unggah satu pengguna (Admin/Karyawan) ke koleksi `users`.
  Future<void> pushUser(User user) async {
    if (!_firebaseReady) return;
    final payload = {
      'name': user.name,
      'role': user.role,
      'pinHash': user.pinHash,
      'isActive': user.isActive,
      'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
      'deviceId': _deviceId,
    };
    try {
      if (_useRestMode) {
        await _ensureRestClient()
            .setDocumentMerge(_colUsers, user.pinHash, payload);
      } else {
        await _firestore
            .collection(_colUsers)
            .doc(user.pinHash)
            .set(payload, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('pushUser error: $e');
    }
  }

  /// Memastikan `deviceId` lokal sudah dimuat sebelum mengirim transaksi Firestore.
  Future<String> _ensureDeviceId() async {
    if (_deviceId.isNotEmpty) return _deviceId;
    final prefs = await SharedPreferences.getInstance();
    var savedDevice = prefs.getString(_prefDeviceId);
    if (savedDevice == null || savedDevice.isEmpty) {
      savedDevice = const Uuid().v4();
      await prefs.setString(_prefDeviceId, savedDevice);
    }
    _deviceId = savedDevice;
    return _deviceId;
  }

  /// Menyusun payload Firestore `service_orders` dari nilai form (sebelum insert lokal).
  static Map<String, dynamic> buildOrderPayloadFromFields({
    required String syncUuid,
    required String serviceCode,
    required String customerName,
    required String customerPhone,
    required ServiceDeviceType deviceType,
    required String brandModel,
    required String serialNumber,
    required String accessories,
    required String physicalCondition,
    required String complaint,
    String diagnosis = '',
    String repairAction = '',
    required ServiceStatus status,
    String cancelReason = '',
    String cancelNote = '',
    required int estimatedCost,
    int finalCost = 0,
    required int internalCost,
    String paymentMethod = '',
    required String technicianName,
    required String receivedByName,
    String pickedUpBy = '',
    required String notes,
    required DateTime receivedAt,
    DateTime? checkStartedAt,
    DateTime? checkAlarmAt,
    DateTime? checkFollowupAt,
    DateTime? workStartedAt,
    DateTime? workDeadlineAt,
    DateTime? completedAt,
    DateTime? pickupDeadlineAt,
    DateTime? pickedUpAt,
    DateTime? cancelledAt,
    required DateTime createdAt,
    required DateTime updatedAt,
    String deviceId = '',
  }) {
    return {
      'syncUuid': syncUuid,
      'serviceCode': serviceCode,
      'customerName': customerName.trim(),
      'customerPhone': customerPhone.trim(),
      'deviceType': deviceType.code,
      'brandModel': brandModel.trim(),
      'serialNumber': serialNumber.trim(),
      'accessories': accessories.trim(),
      'physicalCondition': physicalCondition.trim(),
      'complaint': complaint.trim(),
      'diagnosis': diagnosis.trim(),
      'repairAction': repairAction.trim(),
      'status': status.code,
      'cancelReason': cancelReason.trim(),
      'cancelNote': cancelNote.trim(),
      'estimatedCost': estimatedCost,
      'finalCost': finalCost,
      'internalCost': internalCost,
      'paymentMethod': paymentMethod.trim(),
      'technicianName': technicianName.trim(),
      'receivedByName': receivedByName.trim(),
      'pickedUpBy': pickedUpBy.trim(),
      'notes': notes.trim(),
      'receivedAtMs': receivedAt.millisecondsSinceEpoch,
      'checkStartedAtMs': checkStartedAt?.millisecondsSinceEpoch,
      'checkAlarmAtMs': checkAlarmAt?.millisecondsSinceEpoch,
      'checkFollowupAtMs': checkFollowupAt?.millisecondsSinceEpoch,
      'workStartedAtMs': workStartedAt?.millisecondsSinceEpoch,
      'workDeadlineAtMs': workDeadlineAt?.millisecondsSinceEpoch,
      'completedAtMs': completedAt?.millisecondsSinceEpoch,
      'pickupDeadlineAtMs': pickupDeadlineAt?.millisecondsSinceEpoch,
      'pickedUpAtMs': pickedUpAt?.millisecondsSinceEpoch,
      'cancelledAtMs': cancelledAt?.millisecondsSinceEpoch,
      'createdAtMs': createdAt.millisecondsSinceEpoch,
      'updatedAtMs': updatedAt.millisecondsSinceEpoch,
      'deviceId': deviceId,
    };
  }

  Map<String, dynamic> _buildOrderPayload(ServiceOrder order) {
    return buildOrderPayloadFromFields(
      syncUuid: order.syncUuid,
      serviceCode: order.serviceCode,
      customerName: order.customerName,
      customerPhone: order.customerPhone,
      deviceType: ServiceDeviceType.fromCode(order.deviceType),
      brandModel: order.brandModel,
      serialNumber: order.serialNumber,
      accessories: order.accessories,
      physicalCondition: order.physicalCondition,
      complaint: order.complaint,
      diagnosis: order.diagnosis,
      repairAction: order.repairAction,
      status: ServiceStatus.fromCode(order.status),
      cancelReason: order.cancelReason,
      cancelNote: order.cancelNote,
      estimatedCost: order.estimatedCost,
      finalCost: order.finalCost,
      internalCost: order.internalCost,
      paymentMethod: order.paymentMethod,
      technicianName: order.technicianName,
      receivedByName: order.receivedByName,
      pickedUpBy: order.pickedUpBy,
      notes: order.notes,
      receivedAt: order.receivedAt,
      checkStartedAt: order.checkStartedAt,
      checkAlarmAt: order.checkAlarmAt,
      checkFollowupAt: order.checkFollowupAt,
      workStartedAt: order.workStartedAt,
      workDeadlineAt: order.workDeadlineAt,
      completedAt: order.completedAt,
      pickupDeadlineAt: order.pickupDeadlineAt,
      pickedUpAt: order.pickedUpAt,
      cancelledAt: order.cancelledAt,
      createdAt: order.createdAt,
      updatedAt: order.updatedAt,
      deviceId: _deviceId,
    );
  }

  /// Mengalokasikan nomor urut servis baru (`LPTP-001`, dll.) atau memfinalisasi
  /// kode sementara (`LPTP-TMP-XXXX`) secara atomik via **Firestore Transaction**.
  ///
  /// Mengembalikan `null` bila offline / gagal terhubung / timeout agar aplikasi
  /// langsung menyimpan kode sementara secara aman tanpa menghambat kasir.
  Future<String?> allocateOrFinalizeOrderCode({
    required String orderUuid,
    required String prefix,
    Map<String, dynamic>? fullOrderPayload,
  }) async {
    if (kIsWeb || PlatformInfo.isFlutterTest) return null;
    if (!PlatformInfo.isAndroid && !PlatformInfo.isWindows) return null;

    if (!_firebaseReady) {
      await initializeFirebase();
      if (!_firebaseReady) return null;
    }

    final deviceId = await _ensureDeviceId();
    final normalizedPrefix = prefix.trim().toUpperCase();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    try {
      if (_useRestMode) {
        final res = await _ensureRestClient().allocateServiceCodeTransaction(
          orderUuid: orderUuid,
          prefix: normalizedPrefix,
          deviceId: deviceId,
          nowMs: nowMs,
          fullOrderPayload: fullOrderPayload,
        );
        return res.serviceCode;
      }

      // Android SDK: transaksi atomik Firestore (timeout 6 detik agar fallback offline cepat).
      final orderRef = _firestore.collection(_colOrders).doc(orderUuid);
      final counterRef =
          _firestore.collection(_colCounters).doc(normalizedPrefix);

      return await _firestore.runTransaction<String>((tx) async {
        final orderSnap = await tx.get(orderRef);
        if (orderSnap.exists) {
          final remoteCode =
              (orderSnap.data()?['serviceCode'] ?? '').toString().trim();
          if (remoteCode.isNotEmpty &&
              !AppFormatters.isProvisionalServiceCode(remoteCode)) {
            return remoteCode;
          }
        } else if (fullOrderPayload == null) {
          throw StateError(
            'Dokumen service_orders/$orderUuid belum ada dan payload penuh kosong.',
          );
        }

        final counterSnap = await tx.get(counterRef);
        final last = counterSnap.exists
            ? _asInt(counterSnap.data()?['lastNumber'])
            : 0;
        final next = last + 1;
        final finalCode =
            AppFormatters.formatSequentialServiceCode(normalizedPrefix, next);

        tx.set(counterRef, {
          'prefix': normalizedPrefix,
          'lastNumber': next,
          'updatedAtMs': nowMs,
          'deviceId': deviceId,
        });

        if (orderSnap.exists) {
          tx.update(orderRef, {
            'serviceCode': finalCode,
            'updatedAtMs': nowMs,
            'deviceId': deviceId,
          });
        } else {
          final createPayload = Map<String, dynamic>.from(fullOrderPayload!)
            ..['syncUuid'] = orderUuid
            ..['serviceCode'] = finalCode
            ..['updatedAtMs'] = nowMs
            ..['deviceId'] = deviceId;
          tx.set(orderRef, createPayload);
        }

        return finalCode;
      }).timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('allocateOrFinalizeOrderCode fallback ke TMP: $e');
      return null;
    }
  }

  /// Memfinalisasi seluruh order lokal yang masih berkode sementara (`JENIS-TMP-XXXX`)
  /// ke nomor urut permanen Firestore saat perangkat kembali online.
  Future<bool> finalizeProvisionalOrders() async {
    if (_finalizeInFlight || kIsWeb || PlatformInfo.isFlutterTest) return false;
    final dao = _ref.read(serviceDaoProvider);
    final pending = await dao.getProvisionalOrders();
    if (pending.isEmpty) return false;

    if (!_firebaseReady) {
      await initializeFirebase();
      if (!_firebaseReady) return false;
    }

    _finalizeInFlight = true;
    var anyFinalized = false;
    try {
      for (final order in pending) {
        if (_deletedUuidsCache.contains(order.syncUuid)) {
          await dao.deleteOrderByUuid(order.syncUuid);
          continue;
        }

        // Gunakan prefix dari kode sementara (bukan deviceType hasil edit)
        // agar perubahan jenis perangkat tidak mengubah prefix kode (Aturan #7).
        final prefix = AppFormatters.extractServiceCodePrefix(order.serviceCode) ??
            ServiceDeviceType.fromCode(order.deviceType).codePrefix;

        final finalCode = await allocateOrFinalizeOrderCode(
          orderUuid: order.syncUuid,
          prefix: prefix,
          fullOrderPayload: _buildOrderPayload(order),
        );

        // Jika masih offline / gagal, hentikan iterasi sampai percobaan sinkron berikutnya.
        if (finalCode == null ||
            finalCode.isEmpty ||
            AppFormatters.isProvisionalServiceCode(finalCode)) {
          break;
        }

        final result = await dao.finalizeOrderCode(
          syncUuid: order.syncUuid,
          newServiceCode: finalCode,
          addSystemLog: true,
        );
        if (result == null) continue;

        anyFinalized = true;

        // Perbarui tautan alarm lanjutan (Android/SharedPreferences) bila ada.
        await NativeAlarmService.instance.updateServiceCodeLink(
          orderUuid: order.syncUuid,
          oldServiceCode: result.oldServiceCode,
          newServiceCode: finalCode,
        );

        // Dorong order final (memuat kemungkinan edit offline) & semua log yang sudah di-update.
        await pushOrder(result.order);
        for (final log in result.updatedLogs) {
          await pushLog(log);
        }
      }

      if (anyFinalized) {
        await _resyncAlarms();
        _notifyChangedSafe();
      }
      return anyFinalized;
    } finally {
      _finalizeInFlight = false;
    }
  }

  /// Unggah satu data servis ke koleksi `service_orders`.
  Future<void> pushOrder(ServiceOrder order) async {
    if (!_firebaseReady) return;
    // Jangan menimpa kode final cloud dengan kode sementara offline!
    if (AppFormatters.isProvisionalServiceCode(order.serviceCode)) {
      unawaited(finalizeProvisionalOrders());
      return;
    }
    final payload = _buildOrderPayload(order);
    try {
      if (_useRestMode) {
        await _ensureRestClient()
            .setDocumentMerge(_colOrders, order.syncUuid, payload);
      } else {
        await _firestore
            .collection(_colOrders)
            .doc(order.syncUuid)
            .set(payload, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('pushOrder error: $e');
    }
  }

  /// Unggah satu log perubahan status ke `service_logs`.
  Future<void> pushLog(ServiceLog log) async {
    if (!_firebaseReady) return;
    // Tunggu sampai kode sementara diganti nomor urut agar log cloud selalu final.
    if (AppFormatters.isProvisionalServiceCode(log.serviceCode)) return;
    final payload = {
      'syncUuid': log.syncUuid,
      'serviceOrderUuid': log.serviceOrderUuid,
      'serviceCode': log.serviceCode,
      'fromStatus': log.fromStatus,
      'toStatus': log.toStatus,
      'actorName': log.actorName,
      'actorRole': log.actorRole,
      'note': log.note,
      'createdAtMs': log.createdAt.millisecondsSinceEpoch,
      'deviceId': _deviceId,
    };
    try {
      if (_useRestMode) {
        await _ensureRestClient()
            .setDocumentMerge(_colLogs, log.syncUuid, payload);
      } else {
        await _firestore
            .collection(_colLogs)
            .doc(log.syncUuid)
            .set(payload, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('pushLog error: $e');
    }
  }

  /// Hapus data servis di Firestore + tulis tombstone agar ikut terhapus di HP & PC.
  Future<void> deleteOrderRemote(String syncUuid) async {
    if (!_firebaseReady) return;
    _deletedUuidsCache.add(syncUuid);
    final tombstone = {
      'syncUuid': syncUuid,
      'deletedAtMs': DateTime.now().millisecondsSinceEpoch,
      'deviceId': _deviceId,
    };
    try {
      if (_useRestMode) {
        final rest = _ensureRestClient();
        await rest.setDocumentMerge(_colDeletedOrders, syncUuid, tombstone);
        await rest.deleteDocument(_colOrders, syncUuid);
        await rest.deleteDocumentsWhereEquals(
          collection: _colLogs,
          fieldName: 'serviceOrderUuid',
          value: syncUuid,
        );
      } else {
        await _firestore
            .collection(_colDeletedOrders)
            .doc(syncUuid)
            .set(tombstone);
        await _firestore.collection(_colOrders).doc(syncUuid).delete();

        final logQuery = await _firestore
            .collection(_colLogs)
            .where('serviceOrderUuid', isEqualTo: syncUuid)
            .get();
        for (final doc in logQuery.docs) {
          await doc.reference.delete();
        }
      }
    } catch (e) {
      debugPrint('deleteOrderRemote error: $e');
    }
  }

  /// Khusus Admin: menghapus koleksi lama barang & foto di Firebase Firestore
  /// TANPA menghapus database Firebase, koleksi `users`, maupun data servis baru.
  Future<int> cleanupLegacyStockCollections() async {
    if (!_firebaseReady) {
      await initializeFirebase();
      if (!_firebaseReady) {
        throw StateError('Firebase belum terhubung. Pastikan internet aktif.');
      }
    }

    var deletedCount = 0;
    for (final col in _legacyCollections) {
      while (true) {
        final snap = await _firestore.collection(col).limit(200).get();
        if (snap.docs.isEmpty) break;
        final batch = _firestore.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
          deletedCount++;
        }
        await batch.commit();
      }
    }
    return deletedCount;
  }

  Future<void> _applyRemoteUser(Map<String, dynamic> data) async {
    final pinHash = (data['pinHash'] ?? '').toString().trim();
    final name = (data['name'] ?? '').toString().trim();
    final role = (data['role'] ?? UserRole.karyawan.code).toString().trim();
    final isActive = data['isActive'] is bool ? data['isActive'] as bool : true;
    if (pinHash.isEmpty || name.isEmpty) return;

    final existing = await (_db.select(_db.users)
          ..where((u) => u.pinHash.equals(pinHash)))
        .getSingleOrNull();
    if (existing == null) {
      await _db.into(_db.users).insert(
            UsersCompanion.insert(
              name: name,
              role: role,
              pinHash: pinHash,
              isActive: Value(isActive),
            ),
          );
    } else {
      await (_db.update(_db.users)..where((u) => u.id.equals(existing.id)))
          .write(
        UsersCompanion(
          name: Value(name),
          role: Value(role),
          isActive: Value(isActive),
        ),
      );
    }
  }

  Future<bool> _applyRemoteOrder(String uuid, Map<String, dynamic> data) async {
    final serviceCode = (data['serviceCode'] ?? '').toString().trim();
    final customerName = (data['customerName'] ?? '').toString().trim();
    final brandModel = (data['brandModel'] ?? '').toString().trim();
    final complaint = (data['complaint'] ?? '').toString().trim();
    if (serviceCode.isEmpty || customerName.isEmpty || brandModel.isEmpty) {
      return false;
    }

    final receivedAt = _asDateTime(data['receivedAtMs']) ?? DateTime.now();
    final createdAt = _asDateTime(data['createdAtMs']) ?? receivedAt;
    final updatedAt = _asDateTime(data['updatedAtMs']) ?? createdAt;

    return _ref.read(serviceDaoProvider).upsertFromRemote(
          ServiceOrdersCompanion.insert(
            syncUuid: uuid,
            serviceCode: serviceCode,
            customerName: customerName,
            customerPhone: Value((data['customerPhone'] ?? '').toString()),
            deviceType:
                (data['deviceType'] ?? ServiceDeviceType.laptop.code).toString(),
            brandModel: brandModel,
            serialNumber: Value((data['serialNumber'] ?? '').toString()),
            accessories: Value((data['accessories'] ?? '').toString()),
            physicalCondition:
                Value((data['physicalCondition'] ?? '').toString()),
            complaint: complaint.isEmpty ? '-' : complaint,
            diagnosis: Value((data['diagnosis'] ?? '').toString()),
            repairAction: Value((data['repairAction'] ?? '').toString()),
            status:
                Value((data['status'] ?? ServiceStatus.diterima.code).toString()),
            cancelReason: Value((data['cancelReason'] ?? '').toString()),
            cancelNote: Value((data['cancelNote'] ?? '').toString()),
            estimatedCost: Value(_asInt(data['estimatedCost'])),
            finalCost: Value(_asInt(data['finalCost'])),
            internalCost: Value(_asInt(data['internalCost'])),
            paymentMethod: Value((data['paymentMethod'] ?? '').toString()),
            technicianName: Value((data['technicianName'] ?? '').toString()),
            receivedByName: Value((data['receivedByName'] ?? '').toString()),
            pickedUpBy: Value((data['pickedUpBy'] ?? '').toString()),
            notes: Value((data['notes'] ?? '').toString()),
            receivedAt: receivedAt,
            checkStartedAt: Value(_asDateTime(data['checkStartedAtMs'])),
            checkAlarmAt: Value(_asDateTime(data['checkAlarmAtMs'])),
            checkFollowupAt: Value(_asDateTime(data['checkFollowupAtMs'])),
            workStartedAt: Value(_asDateTime(data['workStartedAtMs'])),
            workDeadlineAt: Value(_asDateTime(data['workDeadlineAtMs'])),
            completedAt: Value(_asDateTime(data['completedAtMs'])),
            pickupDeadlineAt: Value(_asDateTime(data['pickupDeadlineAtMs'])),
            pickedUpAt: Value(_asDateTime(data['pickedUpAtMs'])),
            cancelledAt: Value(_asDateTime(data['cancelledAtMs'])),
            createdAt: Value(createdAt),
            updatedAt: Value(updatedAt),
          ),
        );
  }

  Future<void> _applyRemoteLog(String uuid, Map<String, dynamic> data) async {
    final orderUuid = (data['serviceOrderUuid'] ?? '').toString().trim();
    final toStatus = (data['toStatus'] ?? '').toString().trim();
    if (orderUuid.isEmpty || toStatus.isEmpty) return;

    final createdAt = _asDateTime(data['createdAtMs']) ?? DateTime.now();
    await _ref.read(serviceDaoProvider).insertLogFromRemote(
          ServiceLogsCompanion.insert(
            syncUuid: uuid,
            serviceOrderUuid: orderUuid,
            serviceCode: Value((data['serviceCode'] ?? '').toString()),
            fromStatus: Value((data['fromStatus'] ?? '').toString()),
            toStatus: toStatus,
            actorName: Value((data['actorName'] ?? '').toString()),
            actorRole: Value((data['actorRole'] ?? '').toString()),
            note: Value((data['note'] ?? '').toString()),
            createdAt: Value(createdAt),
          ),
        );
  }

  void _notifyChangedSafe() {
    final cb = _onDataChanged;
    if (cb == null) return;
    // Pastikan callback UI/Riverpod dieksekusi aman pada event loop isolate utama
    // (mitigasi thread-safety callback Firestore C++ SDK di Windows).
    Future.microtask(cb);
  }

  Future<void> _notifyRemoteLogEvent(Map<String, dynamic> data) async {
    if (!PlatformInfo.isAndroid) return;
    final orderUuid = (data['serviceOrderUuid'] ?? '').toString();
    final fromStatus = (data['fromStatus'] ?? '').toString();
    final toStatusCode = (data['toStatus'] ?? '').toString();
    final actorName = (data['actorName'] ?? '').toString();
    final actorRole = (data['actorRole'] ?? '').toString();
    final note = (data['note'] ?? '').toString();

    final order =
        await _ref.read(serviceDaoProvider).getOrderByUuid(orderUuid);
    if (order == null) return;

    final toStatus = ServiceStatus.fromCode(toStatusCode);
    final isNew = fromStatus.isEmpty;
    final title = isNew
        ? 'Servis Baru Diterima!'
        : (fromStatus == toStatusCode
            ? 'Update Servis: ${order.serviceCode}'
            : 'Status Servis: ${toStatus.label}');

    await NotificationService.instance.showServiceEventNotification(
      order: order,
      eventTitle: title,
      actorLabel:
          actorRole.isNotEmpty ? '$actorName ($actorRole)' : actorName,
      extraNote: note,
    );
  }

  Future<void> _resyncAlarms() async {
    if (!PlatformInfo.isAndroid) return;
    final orders = await _ref.read(serviceDaoProvider).getActiveOrders();
    await NotificationService.instance.syncServiceAlarms(orders);
  }

  int _asInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is double) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 0;
    return 0;
  }

  DateTime? _asDateTime(dynamic raw) {
    final ms = _asInt(raw);
    if (ms <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  void _setStatus(CloudSyncStatus next) {
    _ref.read(cloudSyncStatusProvider.notifier).update(next);
  }

  void dispose() {
    _windowsPollTimer?.cancel();
    _restClient?.dispose();
    for (final sub in _subs) {
      sub.cancel();
    }
    _subs.clear();
  }
}
