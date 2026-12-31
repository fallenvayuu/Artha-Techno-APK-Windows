import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../services/terbilang_id.dart';
import 'dot_matrix_models.dart';

/// Jenis dokumen nota dot matrix (BR-02 — tanpa laporan laba rugi internal!).
enum NotaDocType {
  penjualan('PJT', 'NOTA PENJUALAN'),
  servis('SRV', 'NOTA SERVIS'),
  retur('RTR', 'NOTA RETUR');

  const NotaDocType(this.prefix, this.title);
  final String prefix;
  final String title;

  static NotaDocType fromPrefix(String? prefix) =>
      NotaDocType.values.firstWhere(
        (e) => e.prefix == prefix,
        orElse: () => NotaDocType.servis,
      );
}

/// Informasi header perusahaan (whitelist).
class NotaHeader {
  const NotaHeader({
    required this.companyName,
    required this.address,
    this.phone = '',
    this.npwp = '',
    this.location = 'UTAMA',
    this.logoId,
  });

  final String companyName;
  final String address;
  final String phone;
  final String npwp;
  final String location;
  final String? logoId;

  Map<String, dynamic> toJson() => {
        'companyName': companyName,
        'address': address,
        'phone': phone,
        'npwp': npwp,
        'location': location,
        if (logoId != null) 'logoId': logoId,
      };

  factory NotaHeader.fromJson(Map<String, dynamic> json) => NotaHeader(
        companyName: (json['companyName'] ?? 'ARTHA TECHNO, CV').toString(),
        address: (json['address'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
        npwp: (json['npwp'] ?? '').toString(),
        location: (json['location'] ?? 'UTAMA').toString(),
        logoId: json['logoId']?.toString(),
      );
}

/// Informasi pelanggan (whitelist).
class NotaCustomer {
  const NotaCustomer({
    this.code = '',
    required this.name,
    this.address = '',
    this.phone = '',
  });

  final String code;
  final String name;
  final String address;
  final String phone;

  Map<String, dynamic> toJson() => {
        'code': code,
        'name': name,
        'address': address,
        'phone': phone,
      };

  factory NotaCustomer.fromJson(Map<String, dynamic> json) => NotaCustomer(
        code: (json['code'] ?? '').toString(),
        name: (json['name'] ?? 'UMUM').toString(),
        address: (json['address'] ?? '').toString(),
        phone: (json['phone'] ?? '').toString(),
      );
}

/// Satu baris item nota (whitelist — TANPA HPP, modal, laba, rugi, margin, atau supplier).
class NotaItem {
  const NotaItem({
    required this.no,
    this.code = '',
    required this.name,
    required this.qty,
    this.unit = 'pcs',
    required this.unitPrice,
    this.discount = 0,
  });

  final int no;
  final String code;
  final String name;
  final double qty;
  final String unit;
  final int unitPrice;
  final int discount;

  int get lineTotal {
    final gross = (qty * unitPrice).round();
    final net = gross - discount;
    return net < 0 ? 0 : net;
  }

  Map<String, dynamic> toJson() => {
        'no': no,
        'code': code,
        'name': name,
        'qty': qty,
        'unit': unit,
        'unitPrice': unitPrice,
        'discount': discount,
      };

  factory NotaItem.fromJson(Map<String, dynamic> json) => NotaItem(
        no: (json['no'] as num?)?.toInt() ?? 1,
        code: (json['code'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        qty: (json['qty'] as num?)?.toDouble() ?? 1.0,
        unit: (json['unit'] ?? 'pcs').toString(),
        unitPrice: (json['unitPrice'] as num?)?.toInt() ?? 0,
        discount: (json['discount'] as num?)?.toInt() ?? 0,
      );
}

/// Informasi pembayaran nota (whitelist).
class NotaPayment {
  const NotaPayment({
    this.method = 'TUNAI',
    required this.paidAmount,
    required this.changeAmount,
    this.remainingDue = 0,
  });

  final String method;
  final int paidAmount;
  final int changeAmount;
  final int remainingDue;

  Map<String, dynamic> toJson() => {
        'method': method,
        'paidAmount': paidAmount,
        'changeAmount': changeAmount,
        'remainingDue': remainingDue,
      };

  factory NotaPayment.fromJson(Map<String, dynamic> json) => NotaPayment(
        method: (json['method'] ?? 'TUNAI').toString(),
        paidAmount: (json['paidAmount'] as num?)?.toInt() ?? 0,
        changeAmount: (json['changeAmount'] as num?)?.toInt() ?? 0,
        remainingDue: (json['remainingDue'] as num?)?.toInt() ?? 0,
      );
}

/// Detail tambahan aman untuk **Nota Servis** (tanpa biaya internal/modal).
class NotaServiceInfo {
  const NotaServiceInfo({
    this.unitLabel = '',
    this.complaint = '',
    this.statusLabel = '',
  });

  final String unitLabel;
  final String complaint;
  final String statusLabel;

  Map<String, dynamic> toJson() => {
        'unitLabel': unitLabel,
        'complaint': complaint,
        'statusLabel': statusLabel,
      };

  factory NotaServiceInfo.fromJson(Map<String, dynamic> json) =>
      NotaServiceInfo(
        unitLabel: (json['unitLabel'] ?? '').toString(),
        complaint: (json['complaint'] ?? '').toString(),
        statusLabel: (json['statusLabel'] ?? '').toString(),
      );
}

/// DTO **WHITELIST** tunggal untuk cetak nota Epson LX-300+II (BR-01, BR-02, FR-09.1).
///
/// Secara struktural **TIDAK MEMILIKI** field HPP, harga beli/modal, laba, rugi,
/// selisih laba, margin, biaya internal, supplier, maupun komisi.
class NotaPrintModel {
  const NotaPrintModel({
    required this.header,
    required this.docType,
    required this.noRef,
    required this.dateTime,
    required this.cashier,
    required this.printCount,
    required this.customer,
    required this.items,
    this.discountTotal = 0,
    this.ppnPercent = 0,
    this.shippingCost = 0,
    required this.payment,
    this.serviceInfo,
    this.notes = '',
    this.warranty = '',
  });

  final NotaHeader header;
  final NotaDocType docType;
  final String noRef;
  final DateTime dateTime;
  final String cashier;
  final int printCount; // 1 = asli; >= 2 = SALINAN / CETAK ULANG (BR-03)
  final NotaCustomer customer;
  final List<NotaItem> items;
  final int discountTotal;
  final double ppnPercent;
  final int shippingCost;
  final NotaPayment payment;
  final NotaServiceInfo? serviceInfo;
  final String notes;
  final String warranty;

  bool get isReprint => printCount >= 2;

  int get subtotal => items.fold<int>(0, (sum, e) => sum + e.lineTotal);

  int get taxableBase {
    final v = subtotal - discountTotal;
    return v < 0 ? 0 : v;
  }

  int get ppnAmount =>
      ppnPercent > 0 ? (taxableBase * ppnPercent / 100.0).round() : 0;

  int get total => taxableBase + ppnAmount + shippingCost;

  String get terbilang => TerbilangId.rupiah(total);

  NotaPrintModel copyWithReprint(int nextPrintCount) {
    return NotaPrintModel(
      header: header,
      docType: docType,
      noRef: noRef,
      dateTime: dateTime,
      cashier: cashier,
      printCount: nextPrintCount < 2 ? 2 : nextPrintCount,
      customer: customer,
      items: items,
      discountTotal: discountTotal,
      ppnPercent: ppnPercent,
      shippingCost: shippingCost,
      payment: payment,
      serviceInfo: serviceInfo,
      notes: notes,
      warranty: warranty,
    );
  }

  /// Konversi **WHITELIST** dari `ServiceOrder`.
  /// Kolom `order.internalCost` **SENGAJA TIDAK PERNAH DIBACA** (FR-09.1).
  factory NotaPrintModel.fromServiceOrder(
    ServiceOrder order, {
    required DotMatrixSettings settings,
    required String cashier,
    int discount = 0,
    int? paidAmount,
    int shippingCost = 0,
    String? paymentMethod,
    int printCount = 1,
  }) {
    final fee = order.finalCost > 0 ? order.finalCost : order.estimatedCost;
    final status = ServiceStatus.fromCode(order.status);
    final unit = '${order.deviceType} ${order.brandModel}'.trim();
    final action = order.repairAction.trim().isNotEmpty
        ? order.repairAction.trim()
        : order.complaint.trim();

    final itemName = action.isNotEmpty ? 'Servis $unit - $action' : 'Servis $unit';
    final effectiveItem = NotaItem(
      no: 1,
      code: order.serviceCode,
      name: itemName,
      qty: 1,
      unit: 'unit',
      unitPrice: fee,
    );

    final netBeforeTax = (fee - discount).clamp(0, 1 << 31).toInt();
    final ppn = settings.showPpn
        ? (netBeforeTax * settings.ppnPercent / 100.0).round()
        : 0;
    final grandTotal = netBeforeTax + ppn + shippingCost;
    final paid = paidAmount ?? grandTotal;
    final change = (paid - grandTotal).clamp(0, 1 << 31).toInt();
    final remaining = (grandTotal - paid).clamp(0, 1 << 31).toInt();
    final method = (paymentMethod != null && paymentMethod.trim().isNotEmpty)
        ? paymentMethod.trim().toUpperCase()
        : (order.paymentMethod.trim().isNotEmpty
            ? order.paymentMethod.trim().toUpperCase()
            : 'TUNAI');

    return NotaPrintModel(
      header: NotaHeader(
        companyName: settings.companyName,
        address: settings.companyAddress,
        phone: settings.companyPhone,
        npwp: settings.companyNpwp,
        location: settings.branchLocation,
      ),
      docType: NotaDocType.servis,
      noRef: order.serviceCode,
      dateTime: DateTime.now(),
      cashier: cashier,
      printCount: printCount,
      customer: NotaCustomer(
        name: order.customerName.trim().isEmpty
            ? 'UMUM'
            : order.customerName.trim(),
        phone: order.customerPhone.trim(),
      ),
      items: [effectiveItem],
      discountTotal: discount,
      ppnPercent: settings.showPpn ? settings.ppnPercent : 0,
      shippingCost: shippingCost,
      payment: NotaPayment(
        method: method,
        paidAmount: paid,
        changeAmount: change,
        remainingDue: remaining,
      ),
      serviceInfo: NotaServiceInfo(
        unitLabel: unit,
        complaint: order.complaint.trim(),
        statusLabel: status.label,
      ),
      notes: settings.footerNote,
      warranty: settings.warrantyNote,
    );
  }

  /// Konversi **WHITELIST** dari arsip MySQL (`ArchiveService` + `ArchiveServiceItem`).
  /// Kolom `totalHpp`, `totalProfit`, `item.hpp`, `item.profit` **TIDAK PERNAH DIBACA** (FR-09.1).
  factory NotaPrintModel.fromArchiveService(
    ArchiveService service,
    List<ArchiveServiceItem> archiveItems, {
    required DotMatrixSettings settings,
    required String cashier,
    int printCount = 1,
  }) {
    final mappedItems = <NotaItem>[];
    if (archiveItems.isNotEmpty) {
      for (var idx = 0; idx < archiveItems.length; idx++) {
        final it = archiveItems[idx];
        mappedItems.add(
          NotaItem(
            no: idx + 1,
            code: it.itemCode.trim(),
            name: it.itemName.trim().isEmpty ? it.kind : it.itemName.trim(),
            qty: it.qty <= 0 ? 1 : it.qty,
            unit: it.kind.trim().toLowerCase() == 'jasa' ? 'jasa' : 'pcs',
            unitPrice: it.unitPrice,
          ),
        );
      }
    } else {
      final unit = '${service.brand} ${service.modelType}'.trim();
      mappedItems.add(
        NotaItem(
          no: 1,
          code: service.serviceCode,
          name: unit.isEmpty ? 'Servis Unit' : 'Servis $unit',
          qty: 1,
          unit: 'unit',
          unitPrice: service.serviceFee + service.sparePartFee,
        ),
      );
    }

    final subtotal = mappedItems.fold<int>(0, (s, e) => s + e.lineTotal);
    final total = (subtotal - service.discount).clamp(0, 1 << 31).toInt();

    return NotaPrintModel(
      header: NotaHeader(
        companyName: settings.companyName,
        address: settings.companyAddress,
        phone: settings.companyPhone,
        npwp: settings.companyNpwp,
        location: settings.branchLocation,
      ),
      docType: NotaDocType.servis,
      noRef: service.serviceCode,
      dateTime: service.serviceDate ?? DateTime.now(),
      cashier: cashier,
      printCount: printCount,
      customer: NotaCustomer(
        code: service.customerCode.trim(),
        name: service.customerName.trim().isEmpty
            ? 'UMUM'
            : service.customerName.trim(),
        address: service.customerAddress.trim(),
        phone: service.customerPhone.trim(),
      ),
      items: mappedItems,
      discountTotal: service.discount,
      ppnPercent: 0,
      payment: NotaPayment(
        method: service.paymentMethod.trim().isEmpty
            ? 'TUNAI'
            : service.paymentMethod.trim().toUpperCase(),
        paidAmount: total,
        changeAmount: 0,
      ),
      serviceInfo: NotaServiceInfo(
        unitLabel: '${service.brand} ${service.modelType}'.trim(),
        complaint: service.complaints.trim(),
        statusLabel: service.statusCode,
      ),
      notes: settings.footerNote,
      warranty: settings.warrantyNote,
    );
  }

  /// Data uji referensi PRD §1.1 & §17.2: `250.000 + 225.000 + 170.000 = 645.000`.
  factory NotaPrintModel.sampleReference({
    required DotMatrixSettings settings,
    String cashier = 'DEWI',
    int printCount = 1,
    NotaDocType docType = NotaDocType.penjualan,
  }) {
    return NotaPrintModel(
      header: NotaHeader(
        companyName: settings.companyName,
        address: settings.companyAddress,
        phone: settings.companyPhone.isEmpty
            ? '0812-3456-7890'
            : settings.companyPhone,
        npwp: settings.companyNpwp,
        location: settings.branchLocation,
      ),
      docType: docType,
      noRef: docType == NotaDocType.penjualan
          ? 'PJT-241226001'
          : 'SRV-241226001',
      dateTime: DateTime(2026, 12, 24, 10, 15),
      cashier: cashier,
      printCount: printCount,
      customer: const NotaCustomer(
        code: 'CUST-0012',
        name: 'BAPAK ANDI',
      ),
      items: const [
        NotaItem(
          no: 1,
          code: 'BRG-0101',
          name: 'Tinta Printer & Paket Isi',
          qty: 1,
          unit: 'pkt',
          unitPrice: 250000,
        ),
        NotaItem(
          no: 2,
          code: 'SRV-0003',
          name: 'Servis Printer Epson',
          qty: 1,
          unit: 'unit',
          unitPrice: 225000,
        ),
        NotaItem(
          no: 3,
          code: 'BRG-0230',
          name: 'Kabel Power Printer',
          qty: 5,
          unit: 'pcs',
          unitPrice: 34000,
        ),
      ],
      discountTotal: 0,
      ppnPercent: settings.showPpn ? settings.ppnPercent : 0,
      payment: const NotaPayment(
        method: 'TUNAI',
        paidAmount: 700000,
        changeAmount: 55000,
      ),
      notes: settings.footerNote,
      warranty: settings.warrantyNote,
    );
  }

  Map<String, dynamic> toJson() => {
        'header': header.toJson(),
        'docType': docType.prefix,
        'noRef': noRef,
        'dateTimeMs': dateTime.millisecondsSinceEpoch,
        'cashier': cashier,
        'printCount': printCount,
        'customer': customer.toJson(),
        'items': items.map((e) => e.toJson()).toList(),
        'discountTotal': discountTotal,
        'ppnPercent': ppnPercent,
        'shippingCost': shippingCost,
        'payment': payment.toJson(),
        if (serviceInfo != null) 'serviceInfo': serviceInfo!.toJson(),
        'notes': notes,
        'warranty': warranty,
      };

  factory NotaPrintModel.fromJson(Map<String, dynamic> json) => NotaPrintModel(
        header: NotaHeader.fromJson(
          Map<String, dynamic>.from(json['header'] as Map),
        ),
        docType: NotaDocType.fromPrefix(json['docType']?.toString()),
        noRef: (json['noRef'] ?? '').toString(),
        dateTime: DateTime.fromMillisecondsSinceEpoch(
          (json['dateTimeMs'] as num?)?.toInt() ?? 0,
        ),
        cashier: (json['cashier'] ?? 'Kasir').toString(),
        printCount: (json['printCount'] as num?)?.toInt() ?? 1,
        customer: NotaCustomer.fromJson(
          Map<String, dynamic>.from(json['customer'] as Map),
        ),
        items: (json['items'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((e) => NotaItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        discountTotal: (json['discountTotal'] as num?)?.toInt() ?? 0,
        ppnPercent: (json['ppnPercent'] as num?)?.toDouble() ?? 0,
        shippingCost: (json['shippingCost'] as num?)?.toInt() ?? 0,
        payment: NotaPayment.fromJson(
          Map<String, dynamic>.from(json['payment'] as Map),
        ),
        serviceInfo: json['serviceInfo'] is Map
            ? NotaServiceInfo.fromJson(
                Map<String, dynamic>.from(json['serviceInfo'] as Map),
              )
            : null,
        notes: (json['notes'] ?? '').toString(),
        warranty: (json['warranty'] ?? '').toString(),
      );
}
