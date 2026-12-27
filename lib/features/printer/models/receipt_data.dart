import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/formatters.dart';
import 'printer_models.dart';

/// Satu baris item pada bukti nota / struk kasir.
class ReceiptItem {
  const ReceiptItem({
    required this.name,
    required this.qty,
    required this.unitPrice,
    int? subtotal,
  }) : _explicitSubtotal = subtotal;

  final String name;
  final int qty;
  final int unitPrice;
  final int? _explicitSubtotal;

  int get subtotal => _explicitSubtotal ?? (qty * unitPrice);

  Map<String, dynamic> toJson() => {
        'name': name,
        'qty': qty,
        'unitPrice': unitPrice,
        'subtotal': subtotal,
      };

  factory ReceiptItem.fromJson(Map<String, dynamic> json) {
    return ReceiptItem(
      name: (json['name'] ?? '').toString(),
      qty: (json['qty'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toInt() ?? 0,
      subtotal: (json['subtotal'] as num?)?.toInt(),
    );
  }
}

/// Model data transaksi lengkap untuk cetak thermal TSPL maupun PDF 80 mm.
class ReceiptData {
  const ReceiptData({
    required this.storeName,
    required this.storeAddress,
    this.storePhone = '',
    required this.invoiceNumber,
    required this.date,
    required this.cashierName,
    this.customerName = 'Umum',
    required this.items,
    int? subtotal,
    this.discount = 0,
    int? total,
    int? paidAmount,
    int? changeAmount,
    this.paymentMethod = 'Tunai',
    this.footerNote =
        'Terima kasih atas kunjungan Anda!\nBarang yang sudah dibeli tidak dapat ditukar/dikembalikan kecuali ada cacat.',
  })  : _explicitSubtotal = subtotal,
        _explicitTotal = total,
        _explicitPaidAmount = paidAmount,
        _explicitChangeAmount = changeAmount;

  final String storeName;
  final String storeAddress;
  final String storePhone;
  final String invoiceNumber;
  final DateTime date;
  final String cashierName;
  final String customerName;
  final List<ReceiptItem> items;
  final int? _explicitSubtotal;
  final int discount;
  final int? _explicitTotal;
  final int? _explicitPaidAmount;
  final int? _explicitChangeAmount;
  final String paymentMethod;
  final String footerNote;

  int get subtotal =>
      _explicitSubtotal ??
      items.fold<int>(0, (sum, item) => sum + item.subtotal);

  int get total {
    final computed = subtotal - discount;
    return _explicitTotal ?? (computed < 0 ? 0 : computed);
  }

  int get paidAmount => _explicitPaidAmount ?? total;

  int get changeAmount {
    if (_explicitChangeAmount != null) return _explicitChangeAmount;
    final diff = paidAmount - total;
    return diff < 0 ? 0 : diff;
  }

  /// Konversi langsung dari data servis (`ServiceOrder`) CV Artha Techno ke nota.
  factory ReceiptData.fromServiceOrder(
    ServiceOrder order, {
    required PrinterSettings settings,
    required String cashierName,
    int? discount,
    int? paidAmount,
    String? paymentMethod,
  }) {
    final serviceFee =
        order.finalCost > 0 ? order.finalCost : order.estimatedCost;
    final status = ServiceStatus.fromCode(order.status);
    final actionText = order.repairAction.trim().isNotEmpty
        ? order.repairAction.trim()
        : order.complaint.trim();
    final isProvisional =
        AppFormatters.isProvisionalServiceCode(order.serviceCode);
    final itemTitle =
        'Servis ${order.deviceType} ${order.brandModel} (${status.label})'
        '${isProvisional ? ' [Kode Sementara]' : ''}';

    final items = <ReceiptItem>[
      ReceiptItem(
        name: actionText.isNotEmpty ? '$itemTitle - $actionText' : itemTitle,
        qty: 1,
        unitPrice: serviceFee,
      ),
    ];

    final effectiveDiscount = discount ?? 0;
    final effectiveTotal =
        (serviceFee - effectiveDiscount).clamp(0, 1 << 31).toInt();
    final effectivePaid = paidAmount ?? effectiveTotal;
    final effectiveMethod = (paymentMethod != null && paymentMethod.isNotEmpty)
        ? paymentMethod
        : (order.paymentMethod.trim().isNotEmpty
            ? order.paymentMethod.trim()
            : 'Tunai');

    return ReceiptData(
      storeName: settings.storeName,
      storeAddress: settings.storeAddress,
      storePhone: settings.storePhone,
      invoiceNumber: order.serviceCode,
      date: DateTime.now(),
      cashierName: cashierName,
      customerName: order.customerName.trim().isEmpty
          ? 'Umum'
          : order.customerName.trim(),
      items: items,
      subtotal: serviceFee,
      discount: effectiveDiscount,
      total: effectiveTotal,
      paidAmount: effectivePaid,
      changeAmount: (effectivePaid - effectiveTotal).clamp(0, 1 << 31).toInt(),
      paymentMethod: effectiveMethod,
      footerNote: settings.footerNote,
    );
  }

  /// Data contoh untuk tombol Tes Cetak & preview PDF.
  factory ReceiptData.sample({
    required PrinterSettings settings,
    String cashierName = 'Kasir',
  }) {
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}01';
    return ReceiptData(
      storeName: settings.storeName,
      storeAddress: settings.storeAddress,
      storePhone: settings.storePhone.isEmpty ? '0812-0000-0000' : settings.storePhone,
      invoiceNumber: 'INV-$stamp',
      date: now,
      cashierName: cashierName,
      customerName: 'Umum (Tes Cetak)',
      items: const [
        ReceiptItem(name: 'Servis Laptop Install OS', qty: 1, unitPrice: 100000),
        ReceiptItem(name: 'Pasta Thermal Premium', qty: 1, unitPrice: 35000),
        ReceiptItem(name: 'Cleaning Kipas & Cek', qty: 1, unitPrice: 45000),
      ],
      discount: 0,
      paidAmount: 200000,
      paymentMethod: 'Tunai',
      footerNote: settings.footerNote,
    );
  }

  Map<String, dynamic> toJson() => {
        'storeName': storeName,
        'storeAddress': storeAddress,
        'storePhone': storePhone,
        'invoiceNumber': invoiceNumber,
        'dateMs': date.millisecondsSinceEpoch,
        'cashierName': cashierName,
        'customerName': customerName,
        'items': items.map((e) => e.toJson()).toList(),
        'subtotal': subtotal,
        'discount': discount,
        'total': total,
        'paidAmount': paidAmount,
        'changeAmount': changeAmount,
        'paymentMethod': paymentMethod,
        'footerNote': footerNote,
      };

  factory ReceiptData.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>? ?? const []);
    return ReceiptData(
      storeName: (json['storeName'] ?? '').toString(),
      storeAddress: (json['storeAddress'] ?? '').toString(),
      storePhone: (json['storePhone'] ?? '').toString(),
      invoiceNumber: (json['invoiceNumber'] ?? '').toString(),
      date: DateTime.fromMillisecondsSinceEpoch(
        (json['dateMs'] as num?)?.toInt() ?? 0,
      ),
      cashierName: (json['cashierName'] ?? '').toString(),
      customerName: (json['customerName'] ?? 'Umum').toString(),
      items: rawItems
          .whereType<Map>()
          .map((e) => ReceiptItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      subtotal: (json['subtotal'] as num?)?.toInt(),
      discount: (json['discount'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt(),
      paidAmount: (json['paidAmount'] as num?)?.toInt(),
      changeAmount: (json['changeAmount'] as num?)?.toInt(),
      paymentMethod: (json['paymentMethod'] ?? 'Tunai').toString(),
      footerNote: (json['footerNote'] ?? '').toString(),
    );
  }
}
