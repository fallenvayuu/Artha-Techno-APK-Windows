import 'package:flutter/material.dart';

/// Pemetaan status layanan dari tabel MySQL lama (`servis.status`).
enum LegacyServiceStatus {
  dikerjakan('dikerjakan', 'Dikerjakan', Color(0xFFB45309)),
  selesai('selesai', 'Selesai', Color(0xFF15803D)),
  diambil('diambil', 'Diambil', Color(0xFF0F766E)),
  cancel('cancel', 'Cancel', Color(0xFFB91C1C));

  const LegacyServiceStatus(this.code, this.label, this.color);

  final String code;
  final String label;
  final Color color;

  static LegacyServiceStatus fromCode(String code) {
    final normalized = code.trim().toLowerCase();
    for (final s in values) {
      if (s.code == normalized) return s;
    }
    return LegacyServiceStatus.dikerjakan;
  }

  /// Konversi dari nilai teks kolom `servis.status` pada database MySQL "komputer".
  static LegacyServiceStatus? fromMysqlStatus(String raw) {
    final norm = raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
    switch (norm) {
      case 'SEDANG DI SERVIS':
        return LegacyServiceStatus.dikerjakan;
      case 'SELESAI DI SERVIS':
        return LegacyServiceStatus.selesai;
      case 'SUDAH DI AMBIL':
      case 'SUDAH DIAMBIL':
        return LegacyServiceStatus.diambil;
      case 'DIBATALKAN':
      case 'CANCEL':
        return LegacyServiceStatus.cancel;
      default:
        return null;
    }
  }
}

/// Hasil parsing satu baris tabel `pelanggan`.
class ParsedPelanggan {
  const ParsedPelanggan({
    required this.code,
    required this.name,
    required this.address,
    required this.phone,
    required this.area,
    required this.sales,
  });

  final String code;
  final String name;
  final String address;
  final String phone;
  final String area;
  final String sales;
}

/// Hasil parsing satu baris tabel `servis`.
class ParsedServis {
  const ParsedServis({
    required this.serviceCode,
    required this.serviceDate,
    required this.customerCode,
    required this.customerName,
    required this.customerAddress,
    required this.customerPhone,
    required this.brand,
    required this.modelType,
    required this.serialOrImei,
    required this.complaints,
    required this.accessories,
    required this.serviceFee,
    required this.sparePartFee,
    required this.discount,
    required this.totalAmount,
    required this.totalHpp,
    required this.totalProfit,
    required this.paidDate,
    required this.returnDate,
    required this.operatorName,
    required this.technicianName,
    required this.paymentMethod,
    required this.status,
    required this.rawStatus,
  });

  final String serviceCode;
  final DateTime? serviceDate;
  final String customerCode;
  final String customerName;
  final String customerAddress;
  final String customerPhone;
  final String brand; // dari kolom `barang` (merek, bukan jenis perangkat)
  final String modelType; // dari kolom `type`
  final String serialOrImei;
  final String complaints;
  final String accessories;
  final int serviceFee;
  final int sparePartFee;
  final int discount;
  final int totalAmount;
  final int totalHpp;
  final int totalProfit;
  final DateTime? paidDate;
  final DateTime? returnDate;
  final String operatorName;
  final String technicianName;
  final String paymentMethod;
  final LegacyServiceStatus status;
  final String rawStatus;
}

/// Hasil parsing satu baris tabel `itemservis`.
class ParsedItemServis {
  const ParsedItemServis({
    required this.serviceCode,
    required this.itemCode,
    required this.itemName,
    required this.qty,
    required this.unitPrice,
    required this.amount,
    required this.hpp,
    required this.profit,
    required this.kind,
    required this.location,
  });

  final String serviceCode;
  final String itemCode;
  final String itemName;
  final double qty;
  final int unitPrice;
  final int amount;
  final int hpp;
  final int profit;
  final String kind;
  final String location;
}

/// Ringkasan pratinjau hasil parsing file dump `.SQL` sebelum dikonfirmasi Admin.
class MysqlImportPreview {
  const MysqlImportPreview({
    required this.fileName,
    required this.customers,
    required this.services,
    required this.items,
    required this.warnings,
    required this.ignoredTables,
  });

  final String fileName;
  final List<ParsedPelanggan> customers;
  final List<ParsedServis> services;
  final List<ParsedItemServis> items;
  final List<String> warnings;
  final int ignoredTables;

  Map<LegacyServiceStatus, int> get statusBreakdown {
    final counts = <LegacyServiceStatus, int>{
      for (final s in LegacyServiceStatus.values) s: 0,
    };
    for (final s in services) {
      counts[s.status] = (counts[s.status] ?? 0) + 1;
    }
    return counts;
  }
}

/// Laporan hasil impor setelah transaksi atomik selesai.
class MysqlImportReport {
  const MysqlImportReport({
    required this.customersInserted,
    required this.customersUpdated,
    required this.servicesInserted,
    required this.servicesUpdated,
    required this.itemsSaved,
    required this.backupFilePath,
    required this.warnings,
    required this.elapsed,
  });

  final int customersInserted;
  final int customersUpdated;
  final int servicesInserted;
  final int servicesUpdated;
  final int itemsSaved;
  final String backupFilePath;
  final List<String> warnings;
  final Duration elapsed;

  int get totalCustomers => customersInserted + customersUpdated;
  int get totalServices => servicesInserted + servicesUpdated;
}
