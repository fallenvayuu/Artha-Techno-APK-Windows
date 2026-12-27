import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';
import '../utils/security_utils.dart';

part 'app_database.g.dart';

/// Tabel pengguna untuk login PIN (Admin & Karyawan).
/// Dipertahankan agar akun & PIN lama tetap berlaku setelah pembaruan.
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 2, max: 80)();
  TextColumn get role => text()(); // admin | karyawan
  TextColumn get pinHash => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Tabel utama proses servis barang diterima beserta jadwal alarm selesai.
class ServiceOrders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get syncUuid => text().withLength(min: 4, max: 80).unique()();
  TextColumn get serviceCode => text().withLength(min: 3, max: 40)();

  // Data customer & unit
  TextColumn get customerName => text().withLength(min: 1, max: 120)();
  TextColumn get customerPhone => text().withDefault(const Constant(''))();
  TextColumn get deviceType => text()(); // Laptop | Komputer | Printer | Lainnya
  TextColumn get brandModel => text().withLength(min: 1, max: 160)();
  TextColumn get serialNumber => text().withDefault(const Constant(''))();
  TextColumn get accessories => text().withDefault(const Constant(''))();
  TextColumn get physicalCondition => text().withDefault(const Constant(''))();

  // Detail keluhan & teknis
  TextColumn get complaint => text()();
  TextColumn get diagnosis => text().withDefault(const Constant(''))();
  TextColumn get repairAction => text().withDefault(const Constant(''))();

  // Status & pembatalan
  TextColumn get status =>
      text().withDefault(const Constant('diterima'))(); // diterima | proses_cek | pengerjaan | selesai | sudah_diambil | dibatalkan
  TextColumn get cancelReason => text().withDefault(const Constant(''))();
  TextColumn get cancelNote => text().withDefault(const Constant(''))();

  // Biaya & pembayaran
  IntColumn get estimatedCost => integer().withDefault(const Constant(0))();
  IntColumn get finalCost => integer().withDefault(const Constant(0))();
  IntColumn get internalCost => integer().withDefault(const Constant(0))(); // Modal (Admin saja)
  TextColumn get paymentMethod => text().withDefault(const Constant(''))();

  // Petugas & catatan
  TextColumn get technicianName => text().withDefault(const Constant(''))();
  TextColumn get receivedByName => text().withDefault(const Constant(''))();
  TextColumn get pickedUpBy => text().withDefault(const Constant(''))();
  TextColumn get notes => text().withDefault(const Constant(''))();

  // Tanggal & jadwal alarm selesai
  DateTimeColumn get receivedAt => dateTime()();
  DateTimeColumn get checkStartedAt => dateTime().nullable()();
  DateTimeColumn get checkAlarmAt => dateTime().nullable()(); // Default +2 hari
  DateTimeColumn get checkFollowupAt => dateTime().nullable()(); // Default +3 hari
  DateTimeColumn get workStartedAt => dateTime().nullable()();
  DateTimeColumn get workDeadlineAt => dateTime().nullable()(); // Default +7 hari sejak mulai pengerjaan
  DateTimeColumn get completedAt => dateTime().nullable()();
  DateTimeColumn get pickupDeadlineAt => dateTime().nullable()(); // Default +30 hari sejak selesai
  DateTimeColumn get pickedUpAt => dateTime().nullable()();
  DateTimeColumn get cancelledAt => dateTime().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Riwayat perubahan status & jadwal alarm (append-only, tersinkron via UUID).
class ServiceLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get syncUuid => text().withLength(min: 4, max: 80).unique()();
  TextColumn get serviceOrderUuid => text().withLength(min: 4, max: 80)();
  TextColumn get serviceCode => text().withDefault(const Constant(''))();
  TextColumn get fromStatus => text().withDefault(const Constant(''))();
  TextColumn get toStatus => text()();
  TextColumn get actorName => text().withDefault(const Constant(''))();
  TextColumn get actorRole => text().withDefault(const Constant(''))();
  TextColumn get note => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Tabel arsip pelanggan dari impor MySQL lama (khusus Windows, TIDAK disinkron ke Firestore/HP).
class ArchiveCustomers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get code => text().unique()(); // pelanggan.kode
  TextColumn get name => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get area => text().withDefault(const Constant(''))();
  TextColumn get sales => text().withDefault(const Constant(''))();
  DateTimeColumn get importedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Tabel arsip servis dari impor MySQL lama (khusus Windows, TIDAK disinkron ke Firestore/HP,
/// dan TIDAK memicu alarm). Kode lama (`SRV-...`) dipertahankan apa adanya.
class ArchiveServices extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get serviceCode => text().unique()(); // servis.kode
  DateTimeColumn get serviceDate => dateTime().nullable()(); // tanggal + jam
  TextColumn get customerCode => text().withDefault(const Constant(''))(); // kode_pelanggan
  TextColumn get customerName => text().withDefault(const Constant(''))();
  TextColumn get customerAddress => text().withDefault(const Constant(''))();
  TextColumn get customerPhone => text().withDefault(const Constant(''))();
  TextColumn get brand => text().withDefault(const Constant(''))(); // servis.barang (merek)
  TextColumn get modelType => text().withDefault(const Constant(''))(); // servis.type
  TextColumn get serialOrImei => text().withDefault(const Constant(''))(); // servis.no_imei
  TextColumn get complaints => text().withDefault(const Constant(''))(); // kerusakan 1-3
  TextColumn get accessories => text().withDefault(const Constant(''))(); // kelengkapan 1-3
  IntColumn get serviceFee => integer().withDefault(const Constant(0))(); // jasa
  IntColumn get sparePartFee => integer().withDefault(const Constant(0))(); // spare_part
  IntColumn get discount => integer().withDefault(const Constant(0))(); // diskon
  IntColumn get totalAmount => integer().withDefault(const Constant(0))(); // jumlah
  IntColumn get totalHpp => integer().withDefault(const Constant(0))(); // totalhpp (Admin)
  IntColumn get totalProfit => integer().withDefault(const Constant(0))(); // totallabarugi (Admin)
  DateTimeColumn get paidDate => dateTime().nullable()(); // tgl_bayar (null jika 1899-12-30)
  DateTimeColumn get returnDate => dateTime().nullable()(); // tanggal_kembali + jamkembali
  TextColumn get operatorName => text().withDefault(const Constant(''))();
  TextColumn get technicianName => text().withDefault(const Constant(''))();
  TextColumn get paymentMethod => text().withDefault(const Constant(''))();
  TextColumn get statusCode => text()(); // dikerjakan | selesai | diambil | cancel
  TextColumn get rawStatus => text().withDefault(const Constant(''))();
  DateTimeColumn get importedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Tabel arsip item servis dari impor MySQL lama (`itemservis`, khusus Windows, lokal saja).
class ArchiveServiceItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get serviceCode => text()(); // itemservis.kode
  TextColumn get itemCode => text().withDefault(const Constant(''))(); // kode_barang
  TextColumn get itemName => text().withDefault(const Constant(''))(); // nama_barang
  RealColumn get qty => real().withDefault(const Constant(0))();
  IntColumn get unitPrice => integer().withDefault(const Constant(0))(); // harga_satuan
  IntColumn get amount => integer().withDefault(const Constant(0))(); // jumlah
  IntColumn get hpp => integer().withDefault(const Constant(0))(); // hpp (Admin)
  IntColumn get profit => integer().withDefault(const Constant(0))(); // labarugi (Admin)
  TextColumn get kind => text().withDefault(const Constant('BARANG'))(); // JASA | BARANG
  TextColumn get location => text().withDefault(const Constant('TOKO'))();
  DateTimeColumn get importedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Mendapatkan path file SQLite lokal aplikasi.
Future<File> getDatabaseFile() async {
  final dir = await getApplicationDocumentsDirectory();
  return File(p.join(dir.path, AppConstants.dbFileName));
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final file = await getDatabaseFile();
    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        rawDb.execute('PRAGMA foreign_keys = ON;');
        rawDb.execute('PRAGMA journal_mode = WAL;');
      },
    );
  });
}

@DriftDatabase(tables: [
  Users,
  ServiceOrders,
  ServiceLogs,
  ArchiveCustomers,
  ArchiveServices,
  ArchiveServiceItems,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seedDefaultUsers();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // Hapus tabel stok/barang lama, pertahankan tabel users (akun & PIN).
            await customStatement('DROP TABLE IF EXISTS stock_transactions;');
            await customStatement('DROP TABLE IF EXISTS serial_numbers;');
            await customStatement('DROP TABLE IF EXISTS items;');
            await m.createTable(serviceOrders);
            await m.createTable(serviceLogs);
          }
          if (from >= 2 && from < 3) {
            // Lepas constraint UNIQUE pada service_code (sync_uuid tetap UNIQUE sebagai ID internal).
            await m.alterTable(TableMigration(serviceOrders));
          }
          if (from < 4) {
            // Tambahkan tabel arsip lokal khusus Windows (terpisah dari CloudSyncService/Firestore).
            await m.createTable(archiveCustomers);
            await m.createTable(archiveServices);
            await m.createTable(archiveServiceItems);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON;');
          final existingUsers = await select(users).get();
          if (existingUsers.isEmpty) {
            await _seedDefaultUsers();
          }
        },
      );

  Future<void> _seedDefaultUsers() async {
    await batch((b) {
      b.insertAll(users, [
        UsersCompanion.insert(
          name: 'Admin Toko',
          role: UserRole.admin.code,
          pinHash: SecurityUtils.hashPin(AppConstants.defaultAdminPin),
        ),
        UsersCompanion.insert(
          name: 'Karyawan',
          role: UserRole.karyawan.code,
          pinHash: SecurityUtils.hashPin(AppConstants.defaultStaffPin),
        ),
      ]);
    });
  }

  /// Menyamakan WAL ke file database utama sebelum backup.
  Future<void> flushForBackup() async {
    await customStatement('PRAGMA wal_checkpoint(FULL);');
  }
}
