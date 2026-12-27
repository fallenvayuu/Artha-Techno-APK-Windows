import 'dart:convert';

import 'package:cv_artha_techno_stok/core/constants/app_constants.dart';
import 'package:cv_artha_techno_stok/core/database/app_database.dart';
import 'package:cv_artha_techno_stok/core/database/daos/service_dao.dart';
import 'package:cv_artha_techno_stok/core/services/firestore_rest_client.dart';
import 'package:cv_artha_techno_stok/core/utils/formatters.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('Format kode servis baru', () {
    test('mapping prefix jenis perangkat sesuai PRD', () {
      expect(ServiceDeviceType.laptop.codePrefix, 'LPTP');
      expect(ServiceDeviceType.komputer.codePrefix, 'KOMP');
      expect(ServiceDeviceType.printer.codePrefix, 'PRNT');
      expect(ServiceDeviceType.lainnya.codePrefix, 'LAIN');
    });

    test('nomor urut minimal 3 digit dan lanjut 1000 setelah 999', () {
      expect(AppFormatters.formatSequentialServiceCode('LPTP', 1), 'LPTP-001');
      expect(AppFormatters.formatSequentialServiceCode('KOMP', 12), 'KOMP-012');
      expect(AppFormatters.formatSequentialServiceCode('PRNT', 999), 'PRNT-999');
      expect(
        AppFormatters.formatSequentialServiceCode('LAIN', 1000),
        'LAIN-1000',
      );
      expect(
        AppFormatters.formatSequentialServiceCode('lptp', 1001),
        'LPTP-1001',
      );
    });

    test('kode sementara offline & kode lama SRV dibedakan dengan akurat', () {
      final tmp = AppFormatters.generateProvisionalServiceCode(
        'LPTP',
        '9d7d5bcd-e3e7-4008-88c4-da102b7e1dd6',
      );
      expect(tmp, 'LPTP-TMP-9D7D');
      expect(AppFormatters.isProvisionalServiceCode(tmp), isTrue);
      expect(AppFormatters.extractServiceCodePrefix(tmp), 'LPTP');
      expect(
        AppFormatters.formatServiceCodeDisplay(tmp),
        'LPTP-TMP-9D7D (Sementara)',
      );

      // Kode lama SRV-... tidak dianggap kode sementara & tidak diubah.
      expect(AppFormatters.isProvisionalServiceCode('SRV-261227-9D7D'), isFalse);
      expect(AppFormatters.extractServiceCodePrefix('SRV-261227-9D7D'), isNull);
      expect(
        AppFormatters.formatServiceCodeDisplay('SRV-261227-9D7D'),
        'SRV-261227-9D7D',
      );

      // Kode final baru bukan kode sementara.
      expect(AppFormatters.isProvisionalServiceCode('LPTP-001'), isFalse);
      expect(AppFormatters.extractServiceCodePrefix('LPTP-001'), isNull);
    });
  });

  group('FirestoreRestClient transaksi counter atomik', () {
    test('order baru membuat counter=1 dan menulis order dalam satu commit', () async {
      final calls = <String>[];
      Map<String, dynamic>? lastCommitBody;

      final mock = MockClient((req) async {
        final path = req.url.path;
        if (path.endsWith(':beginTransaction')) {
          calls.add('beginTransaction');
          return http.Response(jsonEncode({'transaction': 'tx-1'}), 200);
        }
        if (path.endsWith(':batchGet')) {
          calls.add('batchGet');
          return http.Response(
            jsonEncode([
              {'missing': 'projects/test-proj/databases/(default)/documents/service_orders/uuid-1'},
              {'missing': 'projects/test-proj/databases/(default)/documents/service_counters/LPTP'},
            ]),
            200,
          );
        }
        if (path.endsWith(':commit')) {
          calls.add('commit');
          lastCommitBody = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({'writeResults': [{}, {}]}), 200);
        }
        return http.Response('unexpected: ${req.url}', 500);
      });

      final client = FirestoreRestClient(
        projectId: 'test-proj',
        apiKey: 'fake-key',
        httpClient: mock,
      );

      final result = await client.allocateServiceCodeTransaction(
        orderUuid: 'uuid-1',
        prefix: 'LPTP',
        deviceId: 'pc-1',
        nowMs: 1700000000000,
        fullOrderPayload: {
          'syncUuid': 'uuid-1',
          'serviceCode': 'LPTP-TMP-UUID',
          'customerName': 'Budi',
          'brandModel': 'Asus VivoBook',
        },
        backoffDelay: (_) => Duration.zero,
      );

      expect(result.serviceCode, 'LPTP-001');
      expect(result.reusedExisting, isFalse);
      expect(result.sequenceNumber, 1);
      expect(calls, ['batchGet', 'commit']);
      final writes = lastCommitBody!['writes'] as List<dynamic>;
      expect(writes.length, 2);
      final counterWrite = writes[0] as Map<String, dynamic>;
      expect(counterWrite['currentDocument'], {'exists': false});
      final counterFields =
          (counterWrite['update'] as Map<String, dynamic>)['fields']
              as Map<String, dynamic>;
      expect(counterFields['lastNumber'], {'integerValue': '1'});
      final orderWrite = writes[1] as Map<String, dynamic>;
      final orderFields =
          (orderWrite['update'] as Map<String, dynamic>)['fields']
              as Map<String, dynamic>;
      expect(orderFields['serviceCode'], {'stringValue': 'LPTP-001'});
      client.dispose();
    });

    test('retry otomatis saat konflik HTTP 400 FAILED_PRECONDITION (simulasi HP & PC bersamaan)', () async {
      var commitAttempts = 0;
      var counterLast = 0;

      final mock = MockClient((req) async {
        final path = req.url.path;
        if (path.endsWith(':batchGet')) {
          final counterEntry = counterLast == 0
              ? {
                  'missing':
                      'projects/test-proj/databases/(default)/documents/service_counters/LPTP',
                }
              : {
                  'found': {
                    'name':
                        'projects/test-proj/databases/(default)/documents/service_counters/LPTP',
                    'fields': {
                      'prefix': {'stringValue': 'LPTP'},
                      'lastNumber': {'integerValue': '$counterLast'},
                    },
                    'updateTime': '2026-12-27T11:00:00Z',
                  },
                };
          return http.Response(
            jsonEncode([
              {
                'missing':
                    'projects/test-proj/databases/(default)/documents/service_orders/uuid-pc',
              },
              counterEntry,
            ]),
            200,
          );
        }
        if (path.endsWith(':commit')) {
          commitAttempts++;
          if (commitAttempts == 1) {
            // Simulasikan HP baru saja mengambil nomor 1 pada milidetik yang sama.
            counterLast = 1;
            return http.Response(
              jsonEncode({
                'error': {
                  'code': 400,
                  'status': 'FAILED_PRECONDITION',
                  'message': 'the stored version does not match the required base version',
                },
              }),
              400,
            );
          }
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final writes = body['writes'] as List<dynamic>;
          final counterFields = ((writes[0] as Map)['update'] as Map)['fields']
              as Map<String, dynamic>;
          counterLast = int.parse(
            ((counterFields['lastNumber'] as Map)['integerValue']).toString(),
          );
          return http.Response(jsonEncode({'writeResults': [{}, {}]}), 200);
        }
        return http.Response('unexpected', 500);
      });

      final client = FirestoreRestClient(
        projectId: 'test-proj',
        apiKey: 'fake-key',
        httpClient: mock,
      );

      final result = await client.allocateServiceCodeTransaction(
        orderUuid: 'uuid-pc',
        prefix: 'LPTP',
        deviceId: 'pc-1',
        nowMs: 1700000000000,
        fullOrderPayload: {
          'syncUuid': 'uuid-pc',
          'serviceCode': 'LPTP-TMP-UUID',
          'customerName': 'Ani',
          'brandModel': 'Lenovo ThinkPad',
        },
        backoffDelay: (_) => Duration.zero,
      );

      expect(commitAttempts, 2);
      expect(counterLast, 2);
      expect(result.serviceCode, 'LPTP-002');
      expect(result.sequenceNumber, 2);
      client.dispose();
    });

    test('idempoten: order sudah punya kode final di Firestore tidak menaikkan counter', () async {
      var committed = false;

      final mock = MockClient((req) async {
        final path = req.url.path;
        if (path.endsWith(':batchGet')) {
          return http.Response(
            jsonEncode([
              {
                'found': {
                  'name':
                      'projects/test-proj/databases/(default)/documents/service_orders/uuid-done',
                  'fields': {
                    'syncUuid': {'stringValue': 'uuid-done'},
                    'serviceCode': {'stringValue': 'LPTP-005'},
                  },
                },
              },
              {
                'found': {
                  'name':
                      'projects/test-proj/databases/(default)/documents/service_counters/LPTP',
                  'fields': {
                    'lastNumber': {'integerValue': '5'},
                  },
                },
              },
            ]),
            200,
          );
        }
        if (path.endsWith(':commit')) {
          committed = true;
          return http.Response('{}', 200);
        }
        return http.Response('unexpected', 500);
      });

      final client = FirestoreRestClient(
        projectId: 'test-proj',
        apiKey: 'fake-key',
        httpClient: mock,
      );

      final result = await client.allocateServiceCodeTransaction(
        orderUuid: 'uuid-done',
        prefix: 'LPTP',
        deviceId: 'pc-1',
        nowMs: 1700000000000,
        backoffDelay: (_) => Duration.zero,
      );

      expect(result.serviceCode, 'LPTP-005');
      expect(result.reusedExisting, isTrue);
      expect(committed, isFalse);
      client.dispose();
    });

    test('finalisasi order berkode sementara hanya update field serviceCode via updateMask', () async {
      Map<String, dynamic>? commitBody;

      final mock = MockClient((req) async {
        final path = req.url.path;
        if (path.endsWith(':beginTransaction')) {
          return http.Response(jsonEncode({'transaction': 'tx-fin'}), 200);
        }
        if (path.endsWith(':batchGet')) {
          return http.Response(
            jsonEncode([
              {
                'found': {
                  'name':
                      'projects/test-proj/databases/(default)/documents/service_orders/uuid-tmp',
                  'fields': {
                    'syncUuid': {'stringValue': 'uuid-tmp'},
                    'serviceCode': {'stringValue': 'PRNT-TMP-9D7D'},
                  },
                },
              },
              {
                'found': {
                  'name':
                      'projects/test-proj/databases/(default)/documents/service_counters/PRNT',
                  'fields': {
                    'prefix': {'stringValue': 'PRNT'},
                    'lastNumber': {'integerValue': '999'},
                  },
                  'updateTime': '2026-12-27T11:05:00Z',
                },
              },
            ]),
            200,
          );
        }
        if (path.endsWith(':commit')) {
          commitBody = jsonDecode(req.body) as Map<String, dynamic>;
          return http.Response(jsonEncode({'writeResults': [{}, {}]}), 200);
        }
        return http.Response('unexpected', 500);
      });

      final client = FirestoreRestClient(
        projectId: 'test-proj',
        apiKey: 'fake-key',
        httpClient: mock,
      );

      final result = await client.allocateServiceCodeTransaction(
        orderUuid: 'uuid-tmp',
        prefix: 'PRNT',
        deviceId: 'pc-1',
        nowMs: 1700000000000,
        backoffDelay: (_) => Duration.zero,
      );

      expect(result.serviceCode, 'PRNT-1000');
      final writes = commitBody!['writes'] as List<dynamic>;
      final orderWrite = writes[1] as Map<String, dynamic>;
      expect(
        (orderWrite['updateMask'] as Map)['fieldPaths'],
        ['serviceCode', 'updatedAtMs', 'deviceId'],
      );
      client.dispose();
    });
  });

  group('ServiceDao aturan kode servis & migrasi DB', () {
    late AppDatabase db;
    late ServiceDao dao;
    late User actor;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      dao = ServiceDao(db);
      final users = await db.select(db.users).get();
      actor = users.first;
    });

    tearDown(() async {
      await db.close();
    });

    test('edit jenis perangkat tidak mengubah kode servis', () async {
      final now = DateTime(2026, 12, 27, 10, 0);
      final created = await dao.createServiceOrder(
        customerName: 'Budi',
        customerPhone: '081234567890',
        deviceType: ServiceDeviceType.laptop,
        brandModel: 'Asus VivoBook',
        complaint: 'Mati total',
        receivedAt: now,
        checkAlarmAt: now.add(const Duration(days: 2)),
        checkFollowupAt: now.add(const Duration(days: 3)),
        actor: actor,
        syncUuid: '9d7d5bcd-e3e7-4008-88c4-da102b7e1dd6',
        explicitServiceCode: 'LPTP-001',
      );

      final edited = await dao.updateServiceDetails(
        existing: created.order,
        customerName: 'Budi',
        customerPhone: '081234567890',
        deviceType: ServiceDeviceType.komputer,
        brandModel: 'PC Rakitan',
        complaint: 'Mati total',
        receivedAt: now,
        actor: actor,
      );

      expect(edited.order.deviceType, 'Komputer');
      expect(edited.order.serviceCode, 'LPTP-001');
    });

    test('finalisasi TMP ke nomor urut memperbarui order dan seluruh log', () async {
      final now = DateTime(2026, 12, 27, 10, 0);
      final created = await dao.createServiceOrder(
        customerName: 'Siti',
        customerPhone: '081200001111',
        deviceType: ServiceDeviceType.laptop,
        brandModel: 'Acer Aspire',
        complaint: 'LCD pecah',
        receivedAt: now,
        checkAlarmAt: now.add(const Duration(days: 2)),
        checkFollowupAt: now.add(const Duration(days: 3)),
        actor: actor,
        syncUuid: '9d7d5bcd-1111-4008-88c4-da102b7e1dd6',
      );

      expect(created.order.serviceCode, 'LPTP-TMP-9D7D');
      expect(await dao.getProvisionalOrders(), hasLength(1));

      final finalized = await dao.finalizeOrderCode(
        syncUuid: created.order.syncUuid,
        newServiceCode: 'LPTP-001',
        addSystemLog: true,
      );

      expect(finalized, isNotNull);
      expect(finalized!.oldServiceCode, 'LPTP-TMP-9D7D');
      expect(finalized.order.serviceCode, 'LPTP-001');
      expect(await dao.getProvisionalOrders(), isEmpty);
      expect(finalized.updatedLogs.length, 2);
      expect(
        finalized.updatedLogs.every((l) => l.serviceCode == 'LPTP-001'),
        isTrue,
      );
    });

    test('upsertFromRemote menjaga edit offline & tidak menurunkan kode final ke TMP', () async {
      final t1 = DateTime(2026, 12, 27, 10, 0);
      final t2 = DateTime(2026, 12, 27, 10, 5);
      final t3 = DateTime(2026, 12, 27, 10, 10);

      // Order dibuat offline lalu diedit offline (updatedAt = t3).
      final created = await dao.createServiceOrder(
        customerName: 'Andi',
        customerPhone: '0812',
        deviceType: ServiceDeviceType.printer,
        brandModel: 'Epson L3210',
        complaint: 'Tinta macet',
        receivedAt: t1,
        checkAlarmAt: t1.add(const Duration(days: 2)),
        checkFollowupAt: t1.add(const Duration(days: 3)),
        actor: actor,
        syncUuid: 'aaaa1111-2222-3333-4444-555566667777',
      );
      await (db.update(db.serviceOrders)
            ..where((o) => o.syncUuid.equals(created.order.syncUuid)))
          .write(
        ServiceOrdersCompanion(
          complaint: const Value('Tinta macet & roller bunyi'),
          updatedAt: Value(t3),
        ),
      );

      // Remote membawa kode final PRNT-001 dengan updatedAt = t2 (< t3).
      await dao.upsertFromRemote(
        ServiceOrdersCompanion.insert(
          syncUuid: created.order.syncUuid,
          serviceCode: 'PRNT-001',
          customerName: 'Andi',
          deviceType: 'Printer',
          brandModel: 'Epson L3210',
          complaint: 'Tinta macet',
          receivedAt: t1,
          updatedAt: Value(t2),
        ),
      );

      var reloaded = (await dao.getOrderByUuid(created.order.syncUuid))!;
      expect(reloaded.serviceCode, 'PRNT-001');
      expect(reloaded.complaint, 'Tinta macet & roller bunyi');

      // Remote lama membawa kode TMP dengan updatedAt lebih baru -> tetap tidak downgrade!
      await dao.upsertFromRemote(
        ServiceOrdersCompanion.insert(
          syncUuid: created.order.syncUuid,
          serviceCode: 'PRNT-TMP-AAAA',
          customerName: 'Andi',
          deviceType: 'Printer',
          brandModel: 'Epson L3210',
          complaint: 'Tinta macet & roller bunyi',
          receivedAt: t1,
          updatedAt: Value(t3.add(const Duration(minutes: 5))),
        ),
      );

      reloaded = (await dao.getOrderByUuid(created.order.syncUuid))!;
      expect(reloaded.serviceCode, 'PRNT-001');
    });

    test('skema v3 menerima 2 UUID berbeda walau kebetulan berkode TMP sama', () async {
      final now = DateTime(2026, 12, 27, 10, 0);
      await dao.upsertFromRemote(
        ServiceOrdersCompanion.insert(
          syncUuid: 'abcd1111-1111-4000-8000-000000000001',
          serviceCode: 'LPTP-TMP-ABCD',
          customerName: 'Pelanggan A',
          deviceType: 'Laptop',
          brandModel: 'Dell',
          complaint: 'Layar mati',
          receivedAt: now,
        ),
      );
      await dao.upsertFromRemote(
        ServiceOrdersCompanion.insert(
          syncUuid: 'abcd2222-2222-4000-8000-000000000002',
          serviceCode: 'LPTP-TMP-ABCD',
          customerName: 'Pelanggan B',
          deviceType: 'Laptop',
          brandModel: 'HP',
          complaint: 'Keyboard rusak',
          receivedAt: now,
        ),
      );

      final all = await dao.getAllOrders();
      expect(all.length, 2);
      expect(
        all.map((e) => e.customerName).toSet(),
        {'Pelanggan A', 'Pelanggan B'},
      );
    });

    test('migrasi skema v2 ke v3 menjaga data lama SRV dan melepas UNIQUE service_code', () async {
      final rawDb = NativeDatabase.memory();
      final legacyDb = AppDatabase(rawDb);
      // Buka v3 lalu simulasikan kondisi v2 secara eksplisit dengan skema tabel v2.
      await legacyDb.close();

      final migrDb = AppDatabase(
        NativeDatabase.memory(
          setup: (sqlite) {
            sqlite.execute('PRAGMA user_version = 2;');
            sqlite.execute('''
              CREATE TABLE users (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                role TEXT NOT NULL,
                pin_hash TEXT NOT NULL,
                is_active INTEGER NOT NULL DEFAULT 1,
                created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
              );
            ''');
            sqlite.execute('''
              CREATE TABLE service_orders (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                sync_uuid TEXT NOT NULL UNIQUE,
                service_code TEXT NOT NULL UNIQUE,
                customer_name TEXT NOT NULL,
                customer_phone TEXT NOT NULL DEFAULT '',
                device_type TEXT NOT NULL,
                brand_model TEXT NOT NULL,
                serial_number TEXT NOT NULL DEFAULT '',
                accessories TEXT NOT NULL DEFAULT '',
                physical_condition TEXT NOT NULL DEFAULT '',
                complaint TEXT NOT NULL,
                diagnosis TEXT NOT NULL DEFAULT '',
                repair_action TEXT NOT NULL DEFAULT '',
                status TEXT NOT NULL DEFAULT 'diterima',
                cancel_reason TEXT NOT NULL DEFAULT '',
                cancel_note TEXT NOT NULL DEFAULT '',
                estimated_cost INTEGER NOT NULL DEFAULT 0,
                final_cost INTEGER NOT NULL DEFAULT 0,
                internal_cost INTEGER NOT NULL DEFAULT 0,
                payment_method TEXT NOT NULL DEFAULT '',
                technician_name TEXT NOT NULL DEFAULT '',
                received_by_name TEXT NOT NULL DEFAULT '',
                picked_up_by TEXT NOT NULL DEFAULT '',
                notes TEXT NOT NULL DEFAULT '',
                received_at INTEGER NOT NULL,
                check_started_at INTEGER,
                check_alarm_at INTEGER,
                check_followup_at INTEGER,
                work_started_at INTEGER,
                work_deadline_at INTEGER,
                completed_at INTEGER,
                pickup_deadline_at INTEGER,
                picked_up_at INTEGER,
                cancelled_at INTEGER,
                created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)),
                updated_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
              );
            ''');
            sqlite.execute('''
              CREATE TABLE service_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                sync_uuid TEXT NOT NULL UNIQUE,
                service_order_uuid TEXT NOT NULL,
                service_code TEXT NOT NULL DEFAULT '',
                from_status TEXT NOT NULL DEFAULT '',
                to_status TEXT NOT NULL,
                actor_name TEXT NOT NULL DEFAULT '',
                actor_role TEXT NOT NULL DEFAULT '',
                note TEXT NOT NULL DEFAULT '',
                created_at INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER))
              );
            ''');
            sqlite.execute('''
              INSERT INTO service_orders (
                sync_uuid, service_code, customer_name, device_type, brand_model, complaint, received_at
              ) VALUES (
                '9d7d5bcd-e3e7-4008-88c4-da102b7e1dd6',
                'SRV-261227-9D7D',
                'Pelanggan Lama',
                'Komputer',
                'PC Rakitan',
                'Tidak nyala',
                1766800000
              );
            ''');
          },
        ),
      );

      final migrDao = ServiceDao(migrDb);
      final after = await migrDao.getAllOrders();
      expect(after.length, 1);
      expect(after.first.serviceCode, 'SRV-261227-9D7D');

      // Setelah migrasi v3, kode sementara sama pada UUID berbeda tidak ditolak.
      final now = DateTime(2026, 12, 27, 11, 0);
      await migrDao.upsertFromRemote(
        ServiceOrdersCompanion.insert(
          syncUuid: '1111aaaa-1111-4000-8000-000000000001',
          serviceCode: 'KOMP-TMP-1111',
          customerName: 'Offline A',
          deviceType: 'Komputer',
          brandModel: 'PC A',
          complaint: 'Cek',
          receivedAt: now,
        ),
      );
      await migrDao.upsertFromRemote(
        ServiceOrdersCompanion.insert(
          syncUuid: '1111bbbb-2222-4000-8000-000000000002',
          serviceCode: 'KOMP-TMP-1111',
          customerName: 'Offline B',
          deviceType: 'Komputer',
          brandModel: 'PC B',
          complaint: 'Cek',
          receivedAt: now,
        ),
      );

      expect((await migrDao.getAllOrders()).length, 3);
      await migrDb.close();
    });
  });
}
