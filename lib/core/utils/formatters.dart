import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Utilitas format Rupiah, tanggal Bahasa Indonesia, nomor WA, dan parsing angka.
class AppFormatters {
  AppFormatters._();

  static final NumberFormat _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static final NumberFormat _number = NumberFormat.decimalPattern('id_ID');
  static final DateFormat _dateShort = DateFormat('dd MMM yyyy', 'id_ID');
  static final DateFormat _dateNumeric = DateFormat('dd/MM/yyyy', 'id_ID');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, HH:mm', 'id_ID');
  static final DateFormat _timeOnly = DateFormat('HH:mm', 'id_ID');
  static final DateFormat _fileStamp = DateFormat('yyyyMMdd_HHmmss');

  static String rupiah(num value) => _rupiah.format(value);
  static String number(num value) => _number.format(value);
  static String date(DateTime value) => _dateShort.format(value);
  static String dateNumeric(DateTime value) => _dateNumeric.format(value);
  static String dateTime(DateTime value) => _dateTime.format(value);
  static String timeOnly(DateTime value) => _timeOnly.format(value);
  static String fileStamp([DateTime? value]) =>
      _fileStamp.format(value ?? DateTime.now());

  /// Mengubah string Rupiah/angka berformat menjadi integer aman.
  static int parseInt(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return 0;
    return int.tryParse(digits) ?? 0;
  }

  /// Normalisasi nomor telepon Indonesia menjadi format internasional `628...` untuk WhatsApp.
  static String normalizeWhatsAppNumber(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('62')) return digits;
    if (digits.startsWith('0')) return '62${digits.substring(1)}';
    if (digits.startsWith('8')) return '62$digits';
    return digits;
  }

  static final RegExp _provisionalCodePattern =
      RegExp(r'^(LPTP|KOMP|PRNT|LAIN)-TMP-([A-Z0-9]+)$');

  /// Membentuk kode servis urut minimal 3 digit (contoh: `LPTP-001`, `LPTP-1000`).
  static String formatSequentialServiceCode(String prefix, int sequence) {
    final normalizedPrefix = prefix.trim().toUpperCase();
    final safeSeq = sequence < 1 ? 1 : sequence;
    final numPart = safeSeq.toString().padLeft(3, '0');
    return '$normalizedPrefix-$numPart';
  }

  /// Membentuk kode sementara saat offline (contoh: `LPTP-TMP-9D7D`).
  static String generateProvisionalServiceCode(
    String prefix,
    String uuidSeed, {
    int suffixLength = 4,
  }) {
    final normalizedPrefix = prefix.trim().toUpperCase();
    final cleanHex = uuidSeed.replaceAll('-', '').toUpperCase();
    final fallbackHex = cleanHex.isEmpty ? '0000' : cleanHex;
    final len = suffixLength.clamp(4, fallbackHex.length);
    return '$normalizedPrefix-TMP-${fallbackHex.substring(0, len)}';
  }

  /// Mengecek apakah [code] adalah kode sementara offline (`JENIS-TMP-XXXX`).
  /// Kode lama `SRV-...` selalu mengembalikan `false`.
  static bool isProvisionalServiceCode(String code) {
    return _provisionalCodePattern.hasMatch(code.trim().toUpperCase());
  }

  /// Mengambil awalan jenis perangkat (`LPTP`/`KOMP`/`PRNT`/`LAIN`) dari kode sementara.
  /// Mengembalikan `null` untuk kode lama `SRV-...` atau format lainnya.
  static String? extractServiceCodePrefix(String code) {
    final match = _provisionalCodePattern.firstMatch(code.trim().toUpperCase());
    return match?.group(1);
  }

  /// Menampilkan kode servis dengan penanda `(Sementara)` bila belum mendapat nomor urut.
  static String formatServiceCodeDisplay(String code) {
    return isProvisionalServiceCode(code) ? '$code (Sementara)' : code;
  }
}

/// Formatter input angka ribuan Rupiah agar nyaman diketik di layar sentuh.
class ThousandsSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final number = int.tryParse(digits);
    if (number == null) return oldValue;
    final formatted = NumberFormat.decimalPattern('id_ID').format(number);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
