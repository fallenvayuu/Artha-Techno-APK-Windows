/// Exception yang dilempar ketika Privacy Guard mendeteksi field/teks internal
/// terlarang (HPP, Laba, Rugi, Modal, Margin, dll.) pada template atau hasil nota.
class NotaPrivacyViolationException implements Exception {
  const NotaPrivacyViolationException(this.message, this.matchedTokens);

  final String message;
  final List<String> matchedTokens;

  @override
  String toString() => message;
}

/// Penjaga privasi nota sesuai BR-01, BR-02, dan FR-09 PRD Epson LX-300+II.
class NotaPrivacyGuard {
  NotaPrivacyGuard._();

  static final List<RegExp> _forbiddenWordPatterns = [
    RegExp(r'\bhpp\b', caseSensitive: false),
    RegExp(r'\bharga\s+pokok\b', caseSensitive: false),
    RegExp(r'\bharga\s+beli\b', caseSensitive: false),
    RegExp(r'\bmodal\b', caseSensitive: false),
    RegExp(r'\blaba\b', caseSensitive: false),
    RegExp(r'\brugi\b', caseSensitive: false),
    RegExp(r'\bselisih\s+laba\b', caseSensitive: false),
    RegExp(r'\bselisih\b', caseSensitive: false),
    RegExp(r'\bmargin\b', caseSensitive: false),
    RegExp(r'\bmark[\s-]?up\b', caseSensitive: false),
    RegExp(r'\bprofit\b', caseSensitive: false),
    RegExp(r'\bcogs\b', caseSensitive: false),
    RegExp(r'\bbiaya\s+internal\b', caseSensitive: false),
    RegExp(r'\bkomisi\s+sales\b', caseSensitive: false),
    RegExp(r'\bsupplier\b', caseSensitive: false),
  ];

  static final RegExp _forbiddenVariablePattern = RegExp(
    r'\{\s*(HPP|HPP_JUAL|HARGA_POKOK|HARGA_BELI|MODAL|LABA|RUGI|SELISIH|MARGIN|MARKUP|PROFIT|COGS|INTERNAL_COST|SUPPLIER|KOMISI)\s*\}',
    caseSensitive: false,
  );

  /// Daftar whitelist variabel template (FR-05.6).
  static const Set<String> allowedVariables = {
    'NO_REF',
    'TANGGAL',
    'JAM',
    'KASIR',
    'PELANGGAN',
    'SUBTOTAL',
    'DISKON',
    'PPN',
    'TOTAL',
    'TERBILANG',
    'PERUSAHAAN',
    'ALAMAT',
    'TELP',
    'NPWP',
    'LOKASI',
  };

  /// Memindai teks template saat Admin menyimpan pengaturan (FR-09.2).
  /// Menolak variabel di luar whitelist maupun kata-kata terlarang.
  static List<String> findViolationsInTemplate(String text) {
    final found = <String>{};
    for (final m in _forbiddenVariablePattern.allMatches(text)) {
      found.add(m.group(0)!);
    }
    for (final p in _forbiddenWordPatterns) {
      for (final m in p.allMatches(text)) {
        found.add(m.group(0)!);
      }
    }
    // Tolak pula semua variabel `{...}` yang tidak ada di whitelist.
    for (final m in RegExp(r'\{([A-Za-z0-9_]+)\}').allMatches(text)) {
      final token = m.group(1)!.toUpperCase();
      if (!allowedVariables.contains(token)) {
        found.add(m.group(0)!);
      }
    }
    return found.toList();
  }

  static void assertTemplateSafe(String text, {String fieldName = 'Template'}) {
    final violations = findViolationsInTemplate(text);
    if (violations.isNotEmpty) {
      throw NotaPrivacyViolationException(
        '$fieldName ditolak karena mengandung elemen internal terlarang.',
        violations,
      );
    }
  }

  /// Guard runtime (FR-09.3): memindai seluruh baris nota non-catatan sebelum dicetak.
  static void assertRenderedLinesSafe(
    List<String> lines, {
    Set<int> excludedLineIndices = const {},
  }) {
    final found = <String>{};
    for (var i = 0; i < lines.length; i++) {
      if (excludedLineIndices.contains(i)) continue;
      final line = lines[i];
      for (final p in _forbiddenWordPatterns) {
        final match = p.firstMatch(line);
        if (match != null) {
          found.add(match.group(0)!);
        }
      }
    }
    if (found.isNotEmpty) {
      throw NotaPrivacyViolationException(
        'Pencetakan diblokir oleh Privacy Guard karena terdeteksi data internal.',
        found.toList(),
      );
    }
  }

  /// Sanitasi teks ke ASCII cetak aman CP437 (FR-03.4).
  static String sanitizeToAscii(String input) {
    if (input.isEmpty) return '';
    const map = <String, String>{
      'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a',
      'Á': 'A', 'À': 'A', 'Â': 'A', 'Ä': 'A', 'Ã': 'A',
      'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'É': 'E', 'È': 'E', 'Ê': 'E', 'Ë': 'E',
      'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
      'Í': 'I', 'Ì': 'I', 'Î': 'I', 'Ï': 'I',
      'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
      'Ó': 'O', 'Ò': 'O', 'Ô': 'O', 'Ö': 'O', 'Õ': 'O',
      'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
      'Ú': 'U', 'Ù': 'U', 'Û': 'U', 'Ü': 'U',
      'ñ': 'n', 'Ñ': 'N', 'ç': 'c', 'Ç': 'C',
      '–': '-', '—': '-', '−': '-', '•': '-', '·': '.',
      '‘': "'", '’': "'", '“': '"', '”': '"',
      '×': 'x', '÷': '/', '½': '1/2', '¼': '1/4', '¾': '3/4',
      '…': '...', '°': 'o', '±': '+/-', '≤': '<=', '≥': '>=',
      '┌': '+', '┐': '+', '└': '+', '┘': '+', '├': '+', '┤': '+',
      '┬': '+', '┴': '+', '┼': '+', '─': '-', '│': '|',
      '═': '=', '║': '|',
    };

    final sb = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      final mapped = map[ch];
      if (mapped != null) {
        sb.write(mapped);
      } else if (rune == 0x09) {
        sb.write(' ');
      } else if (rune >= 0x20 && rune <= 0x7E) {
        sb.write(ch);
      } else if (rune == 0x0A || rune == 0x0D) {
        sb.write(ch);
      } else {
        sb.write('?');
      }
    }
    return sb.toString();
  }
}
