import 'dart:io';

import 'package:cv_artha_techno_stok/core/database/app_database.dart';
import 'package:cv_artha_techno_stok/core/database/daos/archive_dao.dart';
import 'package:cv_artha_techno_stok/features/archive/models/archive_models.dart';
import 'package:cv_artha_techno_stok/features/archive/presentation/widgets/import_mysql_dialog.dart';
import 'package:cv_artha_techno_stok/features/archive/services/mysql_dump_parser.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MysqlDumpParser unit tests', () {
    test('menangani CR/CRLF campuran, kutip ganda, escape, tabel diabaikan, dan mapping status', () {
      const sample = 'create database komputer;\r'
          'CREATE TABLE `histori` (`pesan` varchar(200));\r\n'
          'INSERT INTO histori VALUES ("abaikan; ini bukan akhir statement"),\r'
          '("baris kedua \\"kutip\\"");\r\n'
          'INSERT INTO pelanggan VALUES ("PL-01","Pelanggan ""Satu""","Jl. A","0812-0001","0","0","False","Pasuruan",""),\r'
          '("PL-02","Pelanggan Dua","Jl. B","-","0","0","False","Pasuruan","");\r\n'
          'INSERT INTO servis VALUES '
          '("SRV-01","2026-11-01","PL-01","EPSON","L3110","SN1","Mati total","100000","50000","10000","140000","1899-12-30","OP1","SEDANG DI SERVIS","KAS","False","Unit","30000","110000","False","False","False","Tinta macet","","Dus","","Nama Lama","Alamat Lama","0899","Teknisi A","0","True","1899-12-30","09:30:00","00:00:00","CASH","0"),\r'
          '("SRV-02","2026-11-02","PL-02","ASUS","A416","","LCD","200000","0","0","200000","1899-12-30","OP1","SELESAI DI SERVIS","KAS","False","Charger","0","200000","True","False","False","","","","","Nama Cadangan","Alamat Cadangan","081111","Teknisi B","0","True","2026-11-05","10:00:00","14:00:00","CASH","0"),\r'
          '("SRV-03","2026-11-03","PL-01","LENOVO","X1","","Engsel","150000","0","0","150000","1899-12-30","OP1","SUDAH DI AMBIL","KAS","False","","0","150000","True","True","False","","","","","","","-","","0","True","2026-11-04","08:00:00","16:00:00","CASH","0"),\r'
          '("SRV-04","2026-11-04","PL-02","ACER","E5","","Batal","0","0","0","0","1899-12-30","OP1","DIBATALKAN","KAS","False","","0","0","False","False","True","","","","","","","-","","0","True","1899-12-30","11:00:00","00:00:00","CASH","0");\r\n'
          'INSERT INTO itemservis VALUES ("SRV-01","KB-1","Head Print","1.00","50000","50000","30000","20000","BARANG","TOKO","True");\r';

      final preview = MysqlDumpParser.parseString(sample, fileName: 'test.sql');
      expect(preview.customers.length, 2);
      expect(preview.services.length, 4);
      expect(preview.items.length, 1);
      expect(preview.ignoredTables, 1);
      expect(preview.warnings, isEmpty);

      // Kutip ganda escaped tetap terbaca benar.
      expect(preview.customers.first.name, 'Pelanggan "Satu"');

      // Status mapping sesuai PRD.
      final byCode = {for (final s in preview.services) s.serviceCode: s};
      expect(byCode['SRV-01']!.status, LegacyServiceStatus.dikerjakan);
      expect(byCode['SRV-02']!.status, LegacyServiceStatus.selesai);
      expect(byCode['SRV-03']!.status, LegacyServiceStatus.diambil);
      expect(byCode['SRV-04']!.status, LegacyServiceStatus.cancel);

      // `barang` disimpan sebagai merek, bukan jenis perangkat.
      expect(byCode['SRV-01']!.brand, 'EPSON');
      expect(byCode['SRV-01']!.modelType, 'L3110');
      expect(byCode['SRV-01']!.complaints, 'Mati total, Tinta macet');
      expect(byCode['SRV-01']!.accessories, 'Unit, Dus');

      // Placeholder tanggal 1899-12-30 diubah menjadi null.
      expect(byCode['SRV-01']!.paidDate, isNull);
      expect(byCode['SRV-01']!.returnDate, isNull);
      expect(byCode['SRV-02']!.returnDate, DateTime(2026, 11, 5, 14, 0));

      // Relasi pelanggan fallback ke servis bila pelanggan.telp == '-'.
      expect(byCode['SRV-01']!.customerPhone, '0812-0001');
      expect(byCode['SRV-02']!.customerPhone, '081111');
    });

    test('file contoh nyata menghasilkan 88 servis, 107 pelanggan, 35 item & impor ulang tidak dobel', () async {
      const samplePath = r'C:\Users\ACER NITRO LITE\Downloads\sampai desember.SQL';
      final file = File(samplePath);
      if (!file.existsSync()) {
        // Lewati bila berjalan di CI tanpa file lokal Downloads pengguna.
        return;
      }

      final preview = await compute(parseMysqlDumpInBackground, samplePath);
      expect(preview.services.length, 88);
      expect(preview.customers.length, 107);
      expect(preview.items.length, 35);
      expect(preview.warnings, isEmpty);
      expect(
        preview.services.every((s) => s.serviceCode.startsWith('SRV-')),
        isTrue,
      );

      final breakdown = preview.statusBreakdown;
      expect(breakdown[LegacyServiceStatus.dikerjakan], 42);
      expect(breakdown[LegacyServiceStatus.selesai], 6);
      expect(breakdown[LegacyServiceStatus.diambil], 34);
      expect(breakdown[LegacyServiceStatus.cancel], 6);

      final db = AppDatabase(NativeDatabase.memory());
      final archiveDao = ArchiveDao(db);
      try {
        // Impor pertama.
        final r1 = await archiveDao.importDumpAtomic(
          preview,
          backupFilePath: 'memory-backup-1',
        );
        expect(r1.servicesInserted, 88);
        expect(r1.servicesUpdated, 0);
        expect(r1.customersInserted, 107);
        expect(r1.customersUpdated, 0);
        expect(r1.itemsSaved, 35);

        // Impor kedua (file sama persis) -> update, NOL data dobel.
        final r2 = await archiveDao.importDumpAtomic(
          preview,
          backupFilePath: 'memory-backup-2',
        );
        expect(r2.servicesInserted, 0);
        expect(r2.servicesUpdated, 88);
        expect(r2.customersInserted, 0);
        expect(r2.customersUpdated, 107);
        expect(r2.itemsSaved, 35);

        expect((await archiveDao.getAllServices()).length, 88);
        expect((await archiveDao.getAllCustomers()).length, 107);
        expect((await archiveDao.getAllItems()).length, 35);

        // Isolasi penuh: tabel sinkronisasi `service_orders` tetap kosong (tidak tersentuh).
        expect((await db.select(db.serviceOrders).get()).isEmpty, isTrue);
        expect((await db.select(db.serviceLogs).get()).isEmpty, isTrue);
      } finally {
        await db.close();
      }
    });

    test('migrasi skema v3 ke v4 menambahkan 3 tabel arsip tanpa menghapus service_orders', () async {
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (sqlite) {
            sqlite.execute('PRAGMA user_version = 3;');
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
                service_code TEXT NOT NULL,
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
                'uuid-active-1', 'LPTP-001', 'Pelanggan Aktif', 'Laptop', 'Asus', 'Cek', 1766800000
              );
            ''');
          },
        ),
      );

      final archiveDao = ArchiveDao(db);
      expect((await db.select(db.serviceOrders).get()).single.serviceCode, 'LPTP-001');
      expect((await archiveDao.getAllServices()).isEmpty, isTrue);
      expect((await archiveDao.getAllCustomers()).isEmpty, isTrue);
      expect((await archiveDao.getAllItems()).isEmpty, isTrue);
      await db.close();
    });
  });
}
