/// Konverter angka integer Rupiah ke kalimat **Terbilang Bahasa Indonesia**.
class TerbilangId {
  TerbilangId._();

  static const List<String> _units = [
    '',
    'satu',
    'dua',
    'tiga',
    'empat',
    'lima',
    'enam',
    'tujuh',
    'delapan',
    'sembilan',
    'sepuluh',
    'sebelas',
  ];

  /// Mengubah [amount] menjadi kalimat huruf kapital awal + akhiran "rupiah".
  /// Contoh: `445000` -> `"Empat ratus empat puluh lima ribu rupiah"`.
  static String rupiah(int amount) {
    final absVal = amount.abs();
    final words = absVal == 0 ? 'nol' : _convert(absVal).trim();
    final prefix = amount < 0 ? 'minus ' : '';
    final sentence = '$prefix$words rupiah';
    return sentence[0].toUpperCase() + sentence.substring(1);
  }

  static String _convert(int n) {
    if (n < 12) return _units[n];
    if (n < 20) return '${_units[n - 10]} belas';
    if (n < 100) {
      final rem = n % 10;
      return '${_units[n ~/ 10]} puluh${rem > 0 ? ' ${_convert(rem)}' : ''}';
    }
    if (n < 200) {
      final rem = n - 100;
      return 'seratus${rem > 0 ? ' ${_convert(rem)}' : ''}';
    }
    if (n < 1000) {
      final rem = n % 100;
      return '${_units[n ~/ 100]} ratus${rem > 0 ? ' ${_convert(rem)}' : ''}';
    }
    if (n < 2000) {
      final rem = n - 1000;
      return 'seribu${rem > 0 ? ' ${_convert(rem)}' : ''}';
    }
    if (n < 1000000) {
      final rem = n % 1000;
      return '${_convert(n ~/ 1000)} ribu${rem > 0 ? ' ${_convert(rem)}' : ''}';
    }
    if (n < 1000000000) {
      final rem = n % 1000000;
      return '${_convert(n ~/ 1000000)} juta${rem > 0 ? ' ${_convert(rem)}' : ''}';
    }
    if (n < 1000000000000) {
      final rem = n % 1000000000;
      return '${_convert(n ~/ 1000000000)} miliar${rem > 0 ? ' ${_convert(rem)}' : ''}';
    }
    final rem = n % 1000000000000;
    return '${_convert(n ~/ 1000000000000)} triliun${rem > 0 ? ' ${_convert(rem)}' : ''}';
  }
}
