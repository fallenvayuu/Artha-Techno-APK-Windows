import 'package:drift/drift.dart';

import '../../../features/archive/models/archive_models.dart';
import '../app_database.dart';

/// DAO khusus tabel arsip lokal MySQL lama (HANYA Windows).
///
/// Terisolasi penuh dari `ServiceDao`, `CloudSyncService`, dan seluruh alarm.
class ArchiveDao {
  ArchiveDao(this._db);
  final AppDatabase _db;

  Stream<List<ArchiveService>> watchAllServices() {
    return (_db.select(_db.archiveServices)
          ..orderBy([
            (s) => OrderingTerm.desc(s.serviceDate),
            (s) => OrderingTerm.desc(s.id),
          ]))
        .watch();
  }

  Future<List<ArchiveService>> getAllServices() {
    return (_db.select(_db.archiveServices)
          ..orderBy([
            (s) => OrderingTerm.desc(s.serviceDate),
            (s) => OrderingTerm.desc(s.id),
          ]))
        .get();
  }

  Future<List<ArchiveCustomer>> getAllCustomers() {
    return _db.select(_db.archiveCustomers).get();
  }

  Future<List<ArchiveServiceItem>> getAllItems() {
    return _db.select(_db.archiveServiceItems).get();
  }

  Stream<List<ArchiveServiceItem>> watchItemsForService(String serviceCode) {
    return (_db.select(_db.archiveServiceItems)
          ..where((i) => i.serviceCode.equals(serviceCode))
          ..orderBy([(i) => OrderingTerm.asc(i.id)]))
        .watch();
  }

  Future<ArchiveCustomer?> getCustomerByCode(String code) {
    if (code.trim().isEmpty) return Future.value(null);
    return (_db.select(_db.archiveCustomers)
          ..where((c) => c.code.equals(code)))
        .getSingleOrNull();
  }

  /// Mengimpor hasil parsing MySQL secara **atomik** (1 transaksi SQLite).
  ///
  /// - Upsert `archive_customers` berdasarkan `code`.
  /// - Upsert `archive_services` berdasarkan `service_code` (`SRV-...` tetap dipertahankan).
  /// - Mengganti `archive_service_items` untuk setiap `service_code` yang tercakup dalam file
  ///   agar impor ulang tidak pernah membuat data dobel.
  /// - Bila terjadi error di tengah proses, seluruh perubahan dibatalkan (rollback).
  Future<MysqlImportReport> importDumpAtomic(
    MysqlImportPreview preview, {
    required String backupFilePath,
  }) async {
    final sw = Stopwatch()..start();
    final now = DateTime.now();

    var customersInserted = 0;
    var customersUpdated = 0;
    var servicesInserted = 0;
    var servicesUpdated = 0;
    var itemsSaved = 0;

    await _db.transaction(() async {
      // 1. Upsert pelanggan lama berdasarkan `kode`.
      for (final c in preview.customers) {
        final existing = await (_db.select(_db.archiveCustomers)
              ..where((row) => row.code.equals(c.code)))
            .getSingleOrNull();
        final companion = ArchiveCustomersCompanion.insert(
          code: c.code,
          name: Value(c.name),
          address: Value(c.address),
          phone: Value(c.phone),
          area: Value(c.area),
          sales: Value(c.sales),
          importedAt: Value(now),
        );
        if (existing == null) {
          await _db.into(_db.archiveCustomers).insert(companion);
          customersInserted++;
        } else {
          await (_db.update(_db.archiveCustomers)
                ..where((row) => row.code.equals(c.code)))
              .write(companion);
          customersUpdated++;
        }
      }

      // 2. Upsert servis lama berdasarkan `service_code` (`SRV-...` tidak berubah).
      final touchedServiceCodes = <String>{};
      for (final s in preview.services) {
        touchedServiceCodes.add(s.serviceCode);
        final existing = await (_db.select(_db.archiveServices)
              ..where((row) => row.serviceCode.equals(s.serviceCode)))
            .getSingleOrNull();
        final companion = ArchiveServicesCompanion.insert(
          serviceCode: s.serviceCode,
          serviceDate: Value(s.serviceDate),
          customerCode: Value(s.customerCode),
          customerName: Value(s.customerName),
          customerAddress: Value(s.customerAddress),
          customerPhone: Value(s.customerPhone),
          brand: Value(s.brand),
          modelType: Value(s.modelType),
          serialOrImei: Value(s.serialOrImei),
          complaints: Value(s.complaints),
          accessories: Value(s.accessories),
          serviceFee: Value(s.serviceFee),
          sparePartFee: Value(s.sparePartFee),
          discount: Value(s.discount),
          totalAmount: Value(s.totalAmount),
          totalHpp: Value(s.totalHpp),
          totalProfit: Value(s.totalProfit),
          paidDate: Value(s.paidDate),
          returnDate: Value(s.returnDate),
          operatorName: Value(s.operatorName),
          technicianName: Value(s.technicianName),
          paymentMethod: Value(s.paymentMethod),
          statusCode: s.status.code,
          rawStatus: Value(s.rawStatus),
          importedAt: Value(now),
        );
        if (existing == null) {
          await _db.into(_db.archiveServices).insert(companion);
          servicesInserted++;
        } else {
          await (_db.update(_db.archiveServices)
                ..where((row) => row.serviceCode.equals(s.serviceCode)))
              .write(companion);
          servicesUpdated++;
        }
      }

      // 3. Ganti itemservis secara idempoten untuk seluruh service_code yang tercakup.
      for (final it in preview.items) {
        touchedServiceCodes.add(it.serviceCode);
      }
      if (touchedServiceCodes.isNotEmpty) {
        await (_db.delete(_db.archiveServiceItems)
              ..where((row) => row.serviceCode.isIn(touchedServiceCodes)))
            .go();
      }
      for (final it in preview.items) {
        await _db.into(_db.archiveServiceItems).insert(
              ArchiveServiceItemsCompanion.insert(
                serviceCode: it.serviceCode,
                itemCode: Value(it.itemCode),
                itemName: Value(it.itemName),
                qty: Value(it.qty),
                unitPrice: Value(it.unitPrice),
                amount: Value(it.amount),
                hpp: Value(it.hpp),
                profit: Value(it.profit),
                kind: Value(it.kind),
                location: Value(it.location),
                importedAt: Value(now),
              ),
            );
        itemsSaved++;
      }
    });

    sw.stop();
    return MysqlImportReport(
      customersInserted: customersInserted,
      customersUpdated: customersUpdated,
      servicesInserted: servicesInserted,
      servicesUpdated: servicesUpdated,
      itemsSaved: itemsSaved,
      backupFilePath: backupFilePath,
      warnings: preview.warnings,
      elapsed: sw.elapsed,
    );
  }
}
