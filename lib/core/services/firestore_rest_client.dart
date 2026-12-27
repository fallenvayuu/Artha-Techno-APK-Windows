import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../utils/formatters.dart';

/// Hasil alokasi nomor urut servis melalui transaksi atomik Firestore.
class AllocateServiceCodeResult {
  const AllocateServiceCodeResult({
    required this.serviceCode,
    required this.reusedExisting,
    this.sequenceNumber,
  });

  final String serviceCode;
  final bool reusedExisting;
  final int? sequenceNumber;
}

/// Representasi dokumen hasil pembacaan dari **Cloud Firestore REST API v1**.
class FirestoreRestDoc {
  const FirestoreRestDoc({
    required this.id,
    required this.data,
  });

  final String id;
  final Map<String, dynamic> data;
}

/// Klien resmi **Google Cloud Firestore REST API v1** untuk target Windows.
///
/// Menggantikan penggunaan runtime C++ desktop SDK (`cloud_firestore` Windows
/// plugin yang berstatus dev/testing) agar sinkronisasi PC memakai endpoint
/// produksi Google Cloud resmi ber-SLA penuh, tanpa crash cache C++ SDK atau
/// masalah thread-safety callback, sambil tetap 100% kompatibel dengan koleksi
/// Android (`users`, `service_orders`, `service_logs`, `deleted_service_orders`).
class FirestoreRestClient {
  FirestoreRestClient({
    required this.projectId,
    required this.apiKey,
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  final String projectId;
  final String apiKey;
  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 12);
  static final Random _random = Random();

  String get _resourceRoot => 'projects/$projectId/databases/(default)/documents';

  String get _baseDocumentsUrl => 'https://firestore.googleapis.com/v1/$_resourceRoot';

  Uri _rpcUri(String method) {
    final keyQuery = apiKey.trim().isNotEmpty
        ? '?key=${Uri.encodeQueryComponent(apiKey)}'
        : '';
    return Uri.parse('$_baseDocumentsUrl:$method$keyQuery');
  }

  Uri _docUri(
    String collection,
    String docId, {
    Map<String, String>? extraQuery,
    List<String>? updateMaskPaths,
  }) {
    final encodedCol = Uri.encodeComponent(collection);
    final encodedId = Uri.encodeComponent(docId);
    final params = <String>[
      if (apiKey.trim().isNotEmpty) 'key=${Uri.encodeQueryComponent(apiKey)}',
      if (extraQuery != null)
        for (final e in extraQuery.entries)
          '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
      if (updateMaskPaths != null)
        for (final path in updateMaskPaths)
          'updateMask.fieldPaths=${Uri.encodeQueryComponent(path)}',
    ];
    final query = params.isEmpty ? '' : '?${params.join('&')}';
    return Uri.parse('$_baseDocumentsUrl/$encodedCol/$encodedId$query');
  }

  Uri _collectionUri(String collection, {int pageSize = 300, String? pageToken}) {
    final encodedCol = Uri.encodeComponent(collection);
    final params = <String>[
      'pageSize=$pageSize',
      if (apiKey.trim().isNotEmpty) 'key=${Uri.encodeQueryComponent(apiKey)}',
      if (pageToken != null && pageToken.isNotEmpty)
        'pageToken=${Uri.encodeQueryComponent(pageToken)}',
    ];
    return Uri.parse('$_baseDocumentsUrl/$encodedCol?${params.join('&')}');
  }

  Uri get _runQueryUri {
    final keyQuery = apiKey.trim().isNotEmpty
        ? '?key=${Uri.encodeQueryComponent(apiKey)}'
        : '';
    return Uri.parse('$_baseDocumentsUrl:runQuery$keyQuery');
  }

  /// Mengecek konektivitas ringan ke endpoint Firestore REST v1.
  Future<bool> checkHealth() async {
    try {
      final resp = await _client
          .get(_collectionUri('users', pageSize: 1))
          .timeout(const Duration(seconds: 8));
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// Membaca seluruh dokumen pada koleksi (mendukung pagination `nextPageToken`).
  Future<List<FirestoreRestDoc>> listDocuments(String collection) async {
    final results = <FirestoreRestDoc>[];
    String? pageToken;

    do {
      final resp = await _client
          .get(_collectionUri(collection, pageSize: 300, pageToken: pageToken))
          .timeout(_timeout);

      if (resp.statusCode == 404) break;
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw StateError(
          'Firestore REST GET $collection gagal (HTTP ${resp.statusCode}): ${resp.body}',
        );
      }

      final body = jsonDecode(resp.body);
      if (body is! Map<String, dynamic>) break;

      final docs = body['documents'];
      if (docs is List) {
        for (final rawDoc in docs) {
          if (rawDoc is! Map) continue;
          final name = (rawDoc['name'] ?? '').toString();
          final id = name.split('/').last;
          final fields = rawDoc['fields'] is Map
              ? Map<String, dynamic>.from(rawDoc['fields'] as Map)
              : const <String, dynamic>{};
          results.add(
            FirestoreRestDoc(
              id: id,
              data: decodeFields(fields),
            ),
          );
        }
      }

      pageToken = body['nextPageToken']?.toString();
    } while (pageToken != null && pageToken.isNotEmpty);

    return results;
  }

  /// Menulis/menggabungkan dokumen (setara `SetOptions(merge: true)`).
  Future<void> setDocumentMerge(
    String collection,
    String docId,
    Map<String, dynamic> data,
  ) async {
    final fieldPaths = data.keys.toList();
    final uri = _docUri(
      collection,
      docId,
      updateMaskPaths: fieldPaths,
    );
    final payload = jsonEncode({'fields': encodeFields(data)});

    final resp = await _client
        .patch(
          uri,
          headers: const {'Content-Type': 'application/json; charset=utf-8'},
          body: payload,
        )
        .timeout(_timeout);

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError(
        'Firestore REST PATCH $collection/$docId gagal (HTTP ${resp.statusCode}): ${resp.body}',
      );
    }
  }

  /// Menghapus dokumen (HTTP 404 dianggap sudah terhapus / sukses).
  Future<void> deleteDocument(String collection, String docId) async {
    final resp = await _client
        .delete(_docUri(collection, docId))
        .timeout(_timeout);
    if (resp.statusCode == 404) return;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError(
        'Firestore REST DELETE $collection/$docId gagal (HTTP ${resp.statusCode}): ${resp.body}',
      );
    }
  }

  /// Menghapus semua dokumen di [collection] yang memiliki `[fieldName] == [value]`.
  Future<int> deleteDocumentsWhereEquals({
    required String collection,
    required String fieldName,
    required String value,
  }) async {
    final queryBody = jsonEncode({
      'structuredQuery': {
        'from': [
          {'collectionId': collection},
        ],
        'where': {
          'fieldFilter': {
            'field': {'fieldPath': fieldName},
            'op': 'EQUAL',
            'value': {'stringValue': value},
          },
        },
        'select': {
          'fields': [
            {'fieldPath': '__name__'},
          ],
        },
      },
    });

    final resp = await _client
        .post(
          _runQueryUri,
          headers: const {'Content-Type': 'application/json; charset=utf-8'},
          body: queryBody,
        )
        .timeout(_timeout);

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError(
        'Firestore REST runQuery $collection gagal (HTTP ${resp.statusCode}): ${resp.body}',
      );
    }

    final decoded = jsonDecode(resp.body);
    if (decoded is! List) return 0;

    var deleted = 0;
    for (final row in decoded) {
      if (row is! Map) continue;
      final doc = row['document'];
      if (doc is! Map) continue;
      final name = (doc['name'] ?? '').toString();
      if (name.isEmpty) continue;
      final docId = name.split('/').last;
      await deleteDocument(collection, docId);
      deleted++;
    }
    return deleted;
  }

  /// Mengalokasikan nomor urut `PREFIX-NNN` secara atomik via **Firestore REST API v1**
  /// (`:batchGet` + `:commit` dengan `currentDocument` precondition `exists: false` /
  /// `updateTime`) dan retry otomatis pada konflik `ALREADY_EXISTS` / `FAILED_PRECONDITION` / `ABORTED`.
  ///
  /// Catatan penting (teruji langsung di `aplikasi-artha-techno`):
  /// Endpoint `:beginTransaction` mode `readWrite` menolak request tanpa OAuth2/Auth token
  /// dengan `HTTP 403 PERMISSION_DENIED`. Pola `:batchGet` + `:commit` ber-precondition ini
  /// memberikan jaminan atomik *optimistic concurrency* yang setara tanpa butuh token OAuth2.
  ///
  /// Idempoten per [orderUuid]: bila dokumen `service_orders/{orderUuid}` sudah memiliki
  /// kode final (bukan kode sementara `TMP`), kode tersebut dipakai ulang tanpa menaikkan
  /// counter `service_counters/{prefix}`.
  Future<AllocateServiceCodeResult> allocateServiceCodeTransaction({
    required String orderUuid,
    required String prefix,
    required String deviceId,
    required int nowMs,
    Map<String, dynamic>? fullOrderPayload,
    int maxRetries = 6,
    Duration requestTimeout = const Duration(seconds: 6),
    Duration Function(int attempt)? backoffDelay,
  }) async {
    final normalizedPrefix = prefix.trim().toUpperCase();
    final orderDocName = '$_resourceRoot/service_orders/$orderUuid';
    final counterDocName = '$_resourceRoot/service_counters/$normalizedPrefix';

    Object? lastError;

    for (var attempt = 0; attempt < maxRetries; attempt++) {
      try {
        // 1. Baca order & counter sekaligus dalam 1 round-trip (:batchGet).
        final batchResp = await _client
            .post(
              _rpcUri('batchGet'),
              headers: const {'Content-Type': 'application/json; charset=utf-8'},
              body: jsonEncode({
                'documents': [orderDocName, counterDocName],
              }),
            )
            .timeout(requestTimeout);

        if (batchResp.statusCode < 200 || batchResp.statusCode >= 300) {
          if (_isTransactionConflict(batchResp) && attempt + 1 < maxRetries) {
            await _delayBeforeRetry(attempt, backoffDelay);
            continue;
          }
          throw StateError(
            'Firestore REST batchGet gagal (HTTP ${batchResp.statusCode}): ${batchResp.body}',
          );
        }

        Map<String, dynamic>? orderFound;
        Map<String, dynamic>? counterFound;

        final batchDecoded = jsonDecode(batchResp.body);
        if (batchDecoded is List) {
          for (final item in batchDecoded) {
            if (item is! Map) continue;
            final found = item['found'];
            if (found is! Map) continue;
            final foundMap = Map<String, dynamic>.from(found);
            final name = (foundMap['name'] ?? '').toString();
            if (name.endsWith('/service_orders/$orderUuid')) {
              orderFound = foundMap;
            } else if (name.endsWith('/service_counters/$normalizedPrefix')) {
              counterFound = foundMap;
            }
          }
        }

        // 2. Jika order sudah punya kode final di Firestore, jangan alokasikan nomor baru!
        if (orderFound != null) {
          final rawFields = orderFound['fields'] is Map
              ? Map<String, dynamic>.from(orderFound['fields'] as Map)
              : const <String, dynamic>{};
          final existingData = decodeFields(rawFields);
          final remoteCode = (existingData['serviceCode'] ?? '').toString().trim();
          if (remoteCode.isNotEmpty &&
              !AppFormatters.isProvisionalServiceCode(remoteCode)) {
            return AllocateServiceCodeResult(
              serviceCode: remoteCode,
              reusedExisting: true,
            );
          }
        } else if (fullOrderPayload == null) {
          throw StateError(
            'Dokumen service_orders/$orderUuid tidak ditemukan dan payload penuh kosong.',
          );
        }

        // 3. Hitung nomor urut berikutnya (monotonic: tidak pernah mundur/dipakai ulang).
        var lastNumber = 0;
        String? counterUpdateTime;
        if (counterFound != null) {
          counterUpdateTime = counterFound['updateTime']?.toString();
          final rawCounterFields = counterFound['fields'] is Map
              ? Map<String, dynamic>.from(counterFound['fields'] as Map)
              : const <String, dynamic>{};
          final counterData = decodeFields(rawCounterFields);
          final rawLast = counterData['lastNumber'];
          if (rawLast is int) {
            lastNumber = rawLast;
          } else if (rawLast is num) {
            lastNumber = rawLast.toInt();
          } else if (rawLast != null) {
            lastNumber = int.tryParse(rawLast.toString()) ?? 0;
          }
        }

        final nextNumber = lastNumber + 1;
        final finalCode =
            AppFormatters.formatSequentialServiceCode(normalizedPrefix, nextNumber);

        // 4. Bangun writes atomik dengan precondition optimistic concurrency:
        //    gagal seluruhnya (atomic) bila counter atau order berubah di antara baca & tulis.
        final counterPayload = <String, dynamic>{
          'prefix': normalizedPrefix,
          'lastNumber': nextNumber,
          'updatedAtMs': nowMs,
          'deviceId': deviceId,
        };

        final counterWrite = <String, dynamic>{
          'update': {
            'name': counterDocName,
            'fields': encodeFields(counterPayload),
          },
          'currentDocument': counterFound == null
              ? {'exists': false}
              : (counterUpdateTime != null && counterUpdateTime.isNotEmpty
                  ? {'updateTime': counterUpdateTime}
                  : {'exists': true}),
        };

        final Map<String, dynamic> orderWrite;
        if (orderFound != null) {
          final orderUpdateTime = orderFound['updateTime']?.toString();
          final orderUpdatePayload = <String, dynamic>{
            'serviceCode': finalCode,
            'updatedAtMs': nowMs,
            'deviceId': deviceId,
          };
          orderWrite = <String, dynamic>{
            'update': {
              'name': orderDocName,
              'fields': encodeFields(orderUpdatePayload),
            },
            'updateMask': {
              'fieldPaths': orderUpdatePayload.keys.toList(),
            },
            'currentDocument':
                (orderUpdateTime != null && orderUpdateTime.isNotEmpty)
                    ? {'updateTime': orderUpdateTime}
                    : {'exists': true},
          };
        } else {
          final orderCreatePayload = Map<String, dynamic>.from(fullOrderPayload!)
            ..['syncUuid'] = orderUuid
            ..['serviceCode'] = finalCode
            ..['updatedAtMs'] = nowMs
            ..['deviceId'] = deviceId;
          orderWrite = <String, dynamic>{
            'update': {
              'name': orderDocName,
              'fields': encodeFields(orderCreatePayload),
            },
            'currentDocument': {'exists': false},
          };
        }

        // 5. Commit atomik (semua sukses atau semua batal).
        final commitResp = await _client
            .post(
              _rpcUri('commit'),
              headers: const {'Content-Type': 'application/json; charset=utf-8'},
              body: jsonEncode({
                'writes': [counterWrite, orderWrite],
              }),
            )
            .timeout(requestTimeout);

        if (commitResp.statusCode >= 200 && commitResp.statusCode < 300) {
          return AllocateServiceCodeResult(
            serviceCode: finalCode,
            reusedExisting: false,
            sequenceNumber: nextNumber,
          );
        }

        lastError = StateError(
          'Firestore REST commit gagal (HTTP ${commitResp.statusCode}): ${commitResp.body}',
        );
        if (_isTransactionConflict(commitResp) && attempt + 1 < maxRetries) {
          await _delayBeforeRetry(attempt, backoffDelay);
          continue;
        }
        throw lastError;
      } catch (e) {
        lastError = e;
        rethrow;
      }
    }

    throw StateError(
      'Alokasi kode servis gagal setelah $maxRetries percobaan: $lastError',
    );
  }

  bool _isTransactionConflict(http.Response resp) {
    if (resp.statusCode == 409 || resp.statusCode == 412) return true;
    try {
      final decoded = jsonDecode(resp.body);
      if (decoded is Map && decoded['error'] is Map) {
        final err = decoded['error'] as Map;
        final status = (err['status'] ?? '').toString().toUpperCase();
        if (status == 'ABORTED' ||
            status == 'FAILED_PRECONDITION' ||
            status == 'ALREADY_EXISTS') {
          return true;
        }
        final code = err['code'];
        if (code == 10 || code == 6 || code == 409 || code == 412) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  Future<void> _delayBeforeRetry(
    int attempt,
    Duration Function(int attempt)? backoffDelay,
  ) async {
    final delay = backoffDelay != null
        ? backoffDelay(attempt)
        : Duration(milliseconds: 120 * (1 << attempt) + _random.nextInt(120));
    await Future<void>.delayed(delay);
  }

  /// Mengubah `Map<String, dynamic>` Dart ke format `fields` Firestore REST v1.
  static Map<String, dynamic> encodeFields(Map<String, dynamic> data) {
    final out = <String, dynamic>{};
    for (final entry in data.entries) {
      out[entry.key] = _encodeValue(entry.value);
    }
    return out;
  }

  static Map<String, dynamic> _encodeValue(dynamic value) {
    if (value == null) return const {'nullValue': null};
    if (value is bool) return {'booleanValue': value};
    if (value is int) return {'integerValue': value.toString()};
    if (value is double) return {'doubleValue': value};
    return {'stringValue': value.toString()};
  }

  /// Mengubah `fields` Firestore REST v1 kembali ke `Map<String, dynamic>` Dart.
  static Map<String, dynamic> decodeFields(Map<String, dynamic> fields) {
    final out = <String, dynamic>{};
    for (final entry in fields.entries) {
      final raw = entry.value;
      if (raw is! Map) continue;
      out[entry.key] = _decodeValue(Map<String, dynamic>.from(raw));
    }
    return out;
  }

  static dynamic _decodeValue(Map<String, dynamic> v) {
    if (v.containsKey('stringValue')) return v['stringValue']?.toString() ?? '';
    if (v.containsKey('integerValue')) {
      final raw = v['integerValue'];
      return raw is int ? raw : (int.tryParse(raw.toString()) ?? 0);
    }
    if (v.containsKey('doubleValue')) {
      final raw = v['doubleValue'];
      return raw is num ? raw.toDouble() : (double.tryParse(raw.toString()) ?? 0.0);
    }
    if (v.containsKey('booleanValue')) return v['booleanValue'] == true;
    if (v.containsKey('timestampValue')) {
      final parsed = DateTime.tryParse(v['timestampValue']?.toString() ?? '');
      return parsed?.millisecondsSinceEpoch;
    }
    if (v.containsKey('nullValue')) return null;
    return null;
  }

  void dispose() {
    _client.close();
  }
}
