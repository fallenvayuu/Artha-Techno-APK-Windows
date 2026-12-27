import 'dart:convert';
import 'dart:io';

import '../models/archive_models.dart';

/// Parser murni Dart untuk file dump MySQL `.SQL` (database `"komputer"`).
///
/// Aturan keamanan & kompatibilitas:
/// - **Tidak pernah** mengeksekusi SQL dan tidak membutuhkan server MySQL.
/// - Hanya membaca tabel `servis`, `pelanggan`, dan `itemservis`; tabel lain diabaikan.
/// - Menangani string tanda kutip ganda (`"..."`), escape (`\"`, `""`, `\\`, `\n`, `\r`, `\t`),
///   `INSERT` multi-baris dalam satu statement, beberapa `INSERT` untuk tabel yang sama,
///   serta akhiran baris campuran (`CR` / `CRLF` / `LF`).
class MysqlDumpParser {
  MysqlDumpParser._();

  static const Set<String> _targetTables = {
    'pelanggan',
    'servis',
    'itemservis',
  };

  static const List<String> _defaultPelangganCols = [
    'kode',
    'nama',
    'alamat',
    'telp',
    'max_piutang',
    'saldo_piutang',
    'tampil',
    'area',
    'sales',
  ];

  static const List<String> _defaultServisCols = [
    'kode',
    'tanggal',
    'kode_pelanggan',
    'barang',
    'type',
    'no_imei',
    'kerusakan',
    'jasa',
    'spare_part',
    'diskon',
    'jumlah',
    'tgl_bayar',
    'operator',
    'status',
    'kode_kas',
    'edit_f',
    'kelengkapan',
    'totalhpp',
    'totallabarugi',
    'selesai',
    'sudahdiambil',
    'dibatalkan',
    'kerusakan2',
    'kerusakan3',
    'kelengkapan2',
    'kelengkapan3',
    'nama_pelanggan',
    'alamat_pelanggan',
    'telp_pelanggan',
    'teknisi',
    'komisi',
    'ambil_komisi',
    'tanggal_kembali',
    'jam',
    'jamkembali',
    'pembayaran',
    'jt',
  ];

  static const List<String> _defaultItemServisCols = [
    'kode',
    'kode_barang',
    'nama_barang',
    'qty',
    'harga_satuan',
    'jumlah',
    'hpp',
    'labarugi',
    'jenis',
    'lokasi',
    'tersimpan',
  ];

  /// Membaca file `.SQL` dari disk sebagai teks (UTF-8 dengan fallback Latin-1).
  static Future<MysqlImportPreview> parseFile(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      throw const FormatException('File .SQL tidak ditemukan.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) {
      throw const FormatException('File .SQL kosong.');
    }
    String rawText;
    try {
      rawText = utf8.decode(bytes);
    } on FormatException {
      rawText = latin1.decode(bytes);
    }

    final fileName = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : path;
    return parseString(rawText, fileName: fileName);
  }

  /// Mem-parse isi teks dump MySQL `.SQL` dan mengembalikan pratinjau terstruktur.
  static MysqlImportPreview parseString(
    String rawSql, {
    String fileName = 'dump.sql',
  }) {
    // Normalisasi seluruh akhiran baris campuran (CRLF / CR -> LF).
    final sql = rawSql.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    final schemas = <String, List<String>>{};
    final customersByCode = <String, ParsedPelanggan>{};
    final servicesByCode = <String, ParsedServis>{};
    final rawServisRows = <Map<String, String>>[];
    final items = <ParsedItemServis>[];
    final warnings = <String>[];
    final ignoredTables = <String>{};

    final statements = _splitStatementsRespectingQuotes(sql);

    for (final stmt in statements) {
      final trimmed = stmt.trim();
      if (trimmed.isEmpty) continue;

      final createMatch = RegExp(
        r'^CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?(?:[`"\[]?[\w$-]+[`"\]]?\.)?[`"\[]?([\w$-]+)[`"\]]?\s*\(([\s\S]*)\)\s*$',
        caseSensitive: false,
      ).firstMatch(trimmed);

      if (createMatch != null) {
        final table = createMatch.group(1)!.toLowerCase();
        if (_targetTables.contains(table)) {
          final cols = _extractCreateTableColumns(createMatch.group(2)!);
          if (cols.isNotEmpty) schemas[table] = cols;
        } else {
          ignoredTables.add(table);
        }
        continue;
      }

      final insertMatch = RegExp(
        r'^INSERT\s+(?:IGNORE\s+)?INTO\s+(?:[`"\[]?[\w$-]+[`"\]]?\.)?[`"\[]?([\w$-]+)[`"\]]?\s*(?:\(([^)]*)\))?\s*VALUES\s*([\s\S]*)$',
        caseSensitive: false,
      ).firstMatch(trimmed);

      if (insertMatch == null) continue;

      final table = insertMatch.group(1)!.toLowerCase();
      if (!_targetTables.contains(table)) {
        ignoredTables.add(table);
        continue;
      }

      final explicitColsRaw = insertMatch.group(2);
      final columns = (explicitColsRaw != null && explicitColsRaw.trim().isNotEmpty)
          ? explicitColsRaw
              .split(',')
              .map((c) => _stripIdentifierQuotes(c.trim()).toLowerCase())
              .where((c) => c.isNotEmpty)
              .toList()
          : (schemas[table] ?? _defaultColumnsFor(table));

      final valuesPart = insertMatch.group(3)!;
      final rows = _parseValueTuples(valuesPart);

      for (var rIdx = 0; rIdx < rows.length; rIdx++) {
        final rowValues = rows[rIdx];
        if (rowValues.length < columns.length) {
          warnings.add(
            'Baris $table ke-${rIdx + 1} dilewati (kolom ${rowValues.length}/${columns.length}).',
          );
          continue;
        }
        final map = <String, String>{};
        for (var i = 0; i < columns.length; i++) {
          map[columns[i]] = rowValues[i];
        }

        if (table == 'pelanggan') {
          final code = (map['kode'] ?? '').trim();
          if (code.isEmpty) {
            warnings.add('Baris pelanggan ke-${rIdx + 1} dilewati (kode kosong).');
            continue;
          }
          customersByCode[code] = ParsedPelanggan(
            code: code,
            name: (map['nama'] ?? '').trim(),
            address: (map['alamat'] ?? '').trim(),
            phone: _cleanPhone(map['telp'] ?? ''),
            area: (map['area'] ?? '').trim(),
            sales: (map['sales'] ?? '').trim(),
          );
        } else if (table == 'servis') {
          rawServisRows.add(map);
        } else if (table == 'itemservis') {
          final serviceCode = (map['kode'] ?? '').trim();
          if (serviceCode.isEmpty) {
            warnings.add('Baris itemservis ke-${rIdx + 1} dilewati (kode kosong).');
            continue;
          }
          items.add(
            ParsedItemServis(
              serviceCode: serviceCode,
              itemCode: (map['kode_barang'] ?? '').trim(),
              itemName: (map['nama_barang'] ?? '').trim(),
              qty: _parseDouble(map['qty']),
              unitPrice: _parseMoneyInt(map['harga_satuan']),
              amount: _parseMoneyInt(map['jumlah']),
              hpp: _parseMoneyInt(map['hpp']),
              profit: _parseMoneyInt(map['labarugi']),
              kind: (map['jenis'] ?? 'BARANG').trim().toUpperCase(),
              location: (map['lokasi'] ?? 'TOKO').trim(),
            ),
          );
        }
      }
    }

    // Relasikan `servis.kode_pelanggan = pelanggan.kode` setelah seluruh tabel terbaca.
    for (var i = 0; i < rawServisRows.length; i++) {
      final map = rawServisRows[i];
      final serviceCode = (map['kode'] ?? '').trim();
      if (serviceCode.isEmpty) {
        warnings.add('Baris servis ke-${i + 1} dilewati (kode kosong).');
        continue;
      }

      final customerCode = (map['kode_pelanggan'] ?? '').trim();
      final customer = customersByCode[customerCode];

      final rawName = (map['nama_pelanggan'] ?? '').trim();
      final rawAddr = (map['alamat_pelanggan'] ?? '').trim();
      final rawPhone = _cleanPhone(map['telp_pelanggan'] ?? '');

      final resolvedName =
          (customer != null && customer.name.isNotEmpty) ? customer.name : rawName;
      final resolvedAddr = (customer != null && customer.address.isNotEmpty)
          ? customer.address
          : rawAddr;
      final resolvedPhone =
          (customer != null && customer.phone.isNotEmpty) ? customer.phone : rawPhone;

      final rawStatus = (map['status'] ?? '').trim();
      var mappedStatus = LegacyServiceStatus.fromMysqlStatus(rawStatus);
      if (mappedStatus == null) {
        // Fallback aman berdasarkan flag boolean MySQL bila status teks tidak dikenal.
        if (_isTrue(map['dibatalkan'])) {
          mappedStatus = LegacyServiceStatus.cancel;
        } else if (_isTrue(map['sudahdiambil'])) {
          mappedStatus = LegacyServiceStatus.diambil;
        } else if (_isTrue(map['selesai'])) {
          mappedStatus = LegacyServiceStatus.selesai;
        } else {
          mappedStatus = LegacyServiceStatus.dikerjakan;
        }
        warnings.add(
          'Status "$rawStatus" pada $serviceCode dipetakan ke ${mappedStatus.label}.',
        );
      }

      final complaints = _joinNonEmpty([
        map['kerusakan'] ?? '',
        map['kerusakan2'] ?? '',
        map['kerusakan3'] ?? '',
      ]);
      final accessories = _joinNonEmpty([
        map['kelengkapan'] ?? '',
        map['kelengkapan2'] ?? '',
        map['kelengkapan3'] ?? '',
      ]);

      servicesByCode[serviceCode] = ParsedServis(
        serviceCode: serviceCode,
        serviceDate: _parseDateTime(map['tanggal'], map['jam']),
        customerCode: customerCode,
        customerName: resolvedName,
        customerAddress: resolvedAddr,
        customerPhone: resolvedPhone,
        brand: (map['barang'] ?? '').trim(),
        modelType: (map['type'] ?? '').trim(),
        serialOrImei: (map['no_imei'] ?? '').trim(),
        complaints: complaints,
        accessories: accessories,
        serviceFee: _parseMoneyInt(map['jasa']),
        sparePartFee: _parseMoneyInt(map['spare_part']),
        discount: _parseMoneyInt(map['diskon']),
        totalAmount: _parseMoneyInt(map['jumlah']),
        totalHpp: _parseMoneyInt(map['totalhpp']),
        totalProfit: _parseMoneyInt(map['totallabarugi']),
        paidDate: _parseDateTime(map['tgl_bayar'], null),
        returnDate: _parseDateTime(map['tanggal_kembali'], map['jamkembali']),
        operatorName: (map['operator'] ?? '').trim(),
        technicianName: (map['teknisi'] ?? '').trim(),
        paymentMethod: (map['pembayaran'] ?? '').trim(),
        status: mappedStatus,
        rawStatus: rawStatus,
      );
    }

    if (servicesByCode.isEmpty && customersByCode.isEmpty && items.isEmpty) {
      throw const FormatException(
        'Tidak ditemukan data tabel servis, pelanggan, atau itemservis di file .SQL ini.',
      );
    }

    return MysqlImportPreview(
      fileName: fileName,
      customers: customersByCode.values.toList(),
      services: servicesByCode.values.toList(),
      items: items,
      warnings: warnings,
      ignoredTables: ignoredTables.length,
    );
  }

  static List<String> _defaultColumnsFor(String table) {
    switch (table) {
      case 'pelanggan':
        return _defaultPelangganCols;
      case 'servis':
        return _defaultServisCols;
      case 'itemservis':
        return _defaultItemServisCols;
      default:
        return const [];
    }
  }

  static String _stripIdentifierQuotes(String raw) {
    var s = raw.trim();
    if (s.length >= 2 &&
        ((s.startsWith('`') && s.endsWith('`')) ||
            (s.startsWith('"') && s.endsWith('"')) ||
            (s.startsWith('[') && s.endsWith(']')))) {
      s = s.substring(1, s.length - 1);
    }
    return s;
  }

  static List<String> _extractCreateTableColumns(String body) {
    final cols = <String>[];
    final lines = body.split('\n');
    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final upper = line.toUpperCase();
      if (upper.startsWith('PRIMARY ') ||
          upper.startsWith('UNIQUE ') ||
          upper.startsWith('KEY ') ||
          upper.startsWith('INDEX ') ||
          upper.startsWith('CONSTRAINT ') ||
          upper.startsWith('FULLTEXT ')) {
        continue;
      }
      final match = RegExp(r'^`([^`]+)`').firstMatch(line);
      if (match != null) {
        cols.add(match.group(1)!.toLowerCase());
      } else {
        final plain = RegExp(r'^([A-Za-z_][\w$]*)').firstMatch(line);
        if (plain != null) cols.add(plain.group(1)!.toLowerCase());
      }
    }
    return cols;
  }

  /// Memecah file SQL menjadi statement per `;` di luar tanda kutip / komentar.
  static List<String> _splitStatementsRespectingQuotes(String sql) {
    final statements = <String>[];
    final buf = StringBuffer();
    final n = sql.length;
    var i = 0;
    String? quote;

    while (i < n) {
      final ch = sql[i];

      if (quote != null) {
        buf.write(ch);
        if (ch == '\\' && i + 1 < n && quote != '`') {
          buf.write(sql[i + 1]);
          i += 2;
          continue;
        }
        if (ch == quote) {
          // Handle doubled quote escape ("") atau ('').
          if (i + 1 < n && sql[i + 1] == quote) {
            buf.write(sql[i + 1]);
            i += 2;
            continue;
          }
          quote = null;
        }
        i++;
        continue;
      }

      // Lewati komentar `-- ...` hingga akhir baris.
      if (ch == '-' && i + 1 < n && sql[i + 1] == '-') {
        while (i < n && sql[i] != '\n') {
          i++;
        }
        continue;
      }

      // Lewati komentar blok `/* ... */`.
      if (ch == '/' && i + 1 < n && sql[i + 1] == '*') {
        i += 2;
        while (i + 1 < n && !(sql[i] == '*' && sql[i + 1] == '/')) {
          i++;
        }
        i += 2;
        continue;
      }

      if (ch == '"' || ch == '\'' || ch == '`') {
        quote = ch;
        buf.write(ch);
        i++;
        continue;
      }

      if (ch == ';') {
        final stmt = buf.toString();
        if (stmt.trim().isNotEmpty) statements.add(stmt);
        buf.clear();
        i++;
        continue;
      }

      buf.write(ch);
      i++;
    }

    final tail = buf.toString();
    if (tail.trim().isNotEmpty) statements.add(tail);
    return statements;
  }

  /// Mem-parse bagian VALUES `(a, b, ...), (c, d, ...)` menjadi daftar baris nilai.
  static List<List<String>> _parseValueTuples(String valuesPart) {
    final rows = <List<String>>[];
    final n = valuesPart.length;
    var i = 0;

    while (i < n) {
      while (i < n && _isWhitespace(valuesPart[i])) {
        i++;
      }
      if (i >= n) break;
      if (valuesPart[i] == ',') {
        i++;
        continue;
      }
      if (valuesPart[i] != '(') break;
      i++; // lewati '('

      final row = <String>[];
      while (i < n) {
        while (i < n && _isWhitespace(valuesPart[i])) {
          i++;
        }
        if (i >= n) break;
        if (valuesPart[i] == ')') {
          i++;
          break;
        }

        final ch = valuesPart[i];
        if (ch == '"' || ch == '\'') {
          final quoteChar = ch;
          i++;
          final sb = StringBuffer();
          while (i < n) {
            final c = valuesPart[i];
            if (c == '\\' && i + 1 < n) {
              final next = valuesPart[i + 1];
              switch (next) {
                case 'n':
                  sb.write('\n');
                  break;
                case 'r':
                  sb.write('\r');
                  break;
                case 't':
                  sb.write('\t');
                  break;
                case '0':
                  break;
                default:
                  sb.write(next);
              }
              i += 2;
              continue;
            }
            if (c == quoteChar) {
              if (i + 1 < n && valuesPart[i + 1] == quoteChar) {
                sb.write(quoteChar);
                i += 2;
                continue;
              }
              i++;
              break;
            }
            sb.write(c);
            i++;
          }
          row.add(sb.toString());
        } else {
          final sb = StringBuffer();
          while (i < n && valuesPart[i] != ',' && valuesPart[i] != ')') {
            sb.write(valuesPart[i]);
            i++;
          }
          final rawToken = sb.toString().trim();
          row.add(rawToken.toUpperCase() == 'NULL' ? '' : rawToken);
        }

        while (i < n && _isWhitespace(valuesPart[i])) {
          i++;
        }
        if (i < n && valuesPart[i] == ',') {
          i++;
          continue;
        }
        if (i < n && valuesPart[i] == ')') {
          i++;
          break;
        }
      }
      if (row.isNotEmpty) rows.add(row);
    }

    return rows;
  }

  static bool _isWhitespace(String ch) {
    final code = ch.codeUnitAt(0);
    return code == 32 || code == 9 || code == 10 || code == 13;
  }

  static bool _isTrue(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    return v == 'true' || v == '1' || v == 'ya';
  }

  static String _cleanPhone(String raw) {
    final t = raw.trim();
    if (t == '-' || t == '--') return '';
    return t;
  }

  static String _joinNonEmpty(List<String> parts) {
    return parts
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && e != '-')
        .join(', ');
  }

  static double _parseDouble(String? raw) {
    final t = (raw ?? '').trim().replaceAll(',', '');
    if (t.isEmpty) return 0;
    return double.tryParse(t) ?? 0;
  }

  static int _parseMoneyInt(String? raw) {
    final d = _parseDouble(raw);
    return d.isFinite ? d.round() : 0;
  }

  /// Mengubah string tanggal (`YYYY-MM-DD`) + jam opsional (`HH:MM:SS`).
  /// Menganggap `1899-12-30`, `0000-00-00`, atau tahun `<= 1900` sebagai `null`.
  static DateTime? _parseDateTime(String? dateRaw, String? timeRaw) {
    final d = (dateRaw ?? '').trim();
    if (d.isEmpty || d == '1899-12-30' || d == '0000-00-00') return null;
    final dateMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(d);
    if (dateMatch == null) return null;

    final year = int.tryParse(dateMatch.group(1)!) ?? 0;
    final month = int.tryParse(dateMatch.group(2)!) ?? 0;
    final day = int.tryParse(dateMatch.group(3)!) ?? 0;
    if (year <= 1900 || month < 1 || month > 12 || day < 1 || day > 31) {
      return null;
    }

    var hour = 0;
    var minute = 0;
    var second = 0;
    final t = (timeRaw ?? '').trim();
    final timeMatch = RegExp(r'^(\d{1,2}):(\d{2})(?::(\d{2}))?').firstMatch(t);
    if (timeMatch != null) {
      hour = (int.tryParse(timeMatch.group(1)!) ?? 0).clamp(0, 23);
      minute = (int.tryParse(timeMatch.group(2)!) ?? 0).clamp(0, 59);
      second = (int.tryParse(timeMatch.group(3) ?? '0') ?? 0).clamp(0, 59);
    }

    return DateTime(year, month, day, hour, minute, second);
  }
}
