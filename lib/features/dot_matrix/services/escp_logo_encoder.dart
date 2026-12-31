import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;

import '../models/dot_matrix_models.dart';

/// Hasil konversi logo 1-bit siap kirim ke perintah `ESC * m nL nH` (FR-04 & §9).
class EncodedEscpLogo {
  const EncodedEscpLogo({
    required this.cacheKey,
    required this.escpMode,
    required this.dpiHorizontal,
    required this.widthDots,
    required this.heightDots,
    required this.strips,
    required this.blackDensityPercent,
    required this.hasSolidBlockWarning,
    required this.autoInverted,
    required this.previewPngBytes,
  });

  final String cacheKey;
  final int escpMode; // 0, 1, 2, 3
  final int dpiHorizontal; // 60, 120, 240
  final int widthDots;
  final int heightDots; // kelipatan 8
  final List<Uint8List> strips; // tiap strip = widthDots byte (8 pin vertical, MSB = atas)
  final double blackDensityPercent;
  final bool hasSolidBlockWarning;
  final bool autoInverted;
  final Uint8List previewPngBytes;

  int get stripCount => strips.length;

  int get totalRawBytes =>
      strips.fold<int>(0, (sum, strip) => sum + strip.length);

  bool get isTooDense => blackDensityPercent > 60.0;

  /// Membangun perintah `ESC * m nL nH d1..dn` untuk satu strip indeks [stripIndex].
  Uint8List stripCommand(int stripIndex) {
    final data = strips[stripIndex];
    final nL = data.length & 0xFF;
    final nH = (data.length >> 8) & 0xFF;
    final out = Uint8List(5 + data.length);
    out[0] = 0x1B; // ESC
    out[1] = 0x2A; // *
    out[2] = escpMode;
    out[3] = nL;
    out[4] = nH;
    out.setAll(5, data);
    return out;
  }

  /// Membangun seluruh urutan byte logo Layout L1 (termasuk `ESC U 1`, `ESC 3 24`,
  /// posisi horizontal `ESC $`, `ESC *`, `CR LF`, lalu kembali `ESC U 0` & `ESC 2`).
  Uint8List buildL1Bytes({required int horizontalOffsetUnits60}) {
    final bb = BytesBuilder(copy: false);
    final x = horizontalOffsetUnits60.clamp(0, 480);
    final xL = x & 0xFF;
    final xH = (x >> 8) & 0xFF;

    bb.add(const [0x1B, 0x55, 0x01]); // ESC U 1 (unidirectional)
    bb.add(const [0x1B, 0x33, 24]); // ESC 3 24 (jarak baris 8/72")
    for (var i = 0; i < strips.length; i++) {
      if (x > 0) {
        bb.add([0x1B, 0x24, xL, xH]); // ESC $ nL nH (1/60")
      }
      bb.add(stripCommand(i));
      bb.add(const [0x0D, 0x0A]); // CR LF -> maju 8/72"
    }
    bb.add(const [0x1B, 0x55, 0x00]); // ESC U 0 (bidirectional)
    bb.add(const [0x1B, 0x32]); // ESC 2 (kembali 1/6")
    return bb.toBytes();
  }
}

/// Encoder gambar logo ke format 1-bit ESC/P 8-pin (`ESC * m nL nH`)
/// dengan koreksi aspek non-uniform, dithering, adjacent-dot filter (m=2/3),
/// mode Hemat Pita, deteksi otomatis logo putih transparan, dan cache SHA-256.
class EscpLogoEncoder {
  EscpLogoEncoder._();

  static const int maxLogoFileBytes = 2 * 1024 * 1024; // 2 MB (FR-04.1)

  static const List<List<int>> _bayer4x4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
  ];

  static final Map<String, EncodedEscpLogo> _cache = {};

  static void clearCache() => _cache.clear();

  static String computeCacheKey(
    Uint8List sourceBytes,
    DotMatrixSettings settings,
  ) {
    final hash = sha256.convert(sourceBytes).toString().substring(0, 16);
    final keyStr = [
      hash,
      settings.effectiveLogoWidthMm.toStringAsFixed(1),
      settings.effectiveLogoHeightMm.toStringAsFixed(1),
      settings.logoQuality.code,
      settings.logoDither.code,
      settings.logoContrast,
      settings.logoBrightness,
      settings.invertLightLogo,
    ].join('|');
    return sha256.convert(utf8.encode(keyStr)).toString().substring(0, 20);
  }

  /// Mengonversi [sourceBytes] (PNG/JPG/BMP/GIF) sesuai [settings].
  /// Memakai cache in-memory bila gambar & pengaturan tidak berubah (FR-04.6).
  static EncodedEscpLogo encode(
    Uint8List sourceBytes,
    DotMatrixSettings settings, {
    bool validateMinWidth = true,
  }) {
    if (sourceBytes.length > maxLogoFileBytes) {
      throw const FormatException('Ukuran logo maksimal 2 MB.');
    }

    final cacheKey = computeCacheKey(sourceBytes, settings);
    final cached = _cache[cacheKey];
    if (cached != null) return cached;

    final decoded = img.decodeImage(sourceBytes);
    if (decoded == null) {
      throw const FormatException(
        'Format gambar logo tidak didukung. Gunakan PNG, JPG, BMP, atau GIF.',
      );
    }
    if (validateMinWidth && decoded.width < 100) {
      throw const FormatException('Lebar gambar logo minimal 100 piksel.');
    }

    final quality = settings.logoQuality;
    final dpiH = quality.dpiHorizontal;
    final targetW = math
        .max(8, (settings.effectiveLogoWidthMm / 25.4 * dpiH).round())
        .clamp(8, 960);
    final rawH = (settings.effectiveLogoHeightMm / 25.4 * 72.0).round();
    final targetH = math.max(8, ((rawH + 7) ~/ 8) * 8);

    // 1. Deteksi logo terang/putih di atas latar transparan (seperti logo asli CV Artha Techno)
    var autoInverted = false;
    final hasAlpha = decoded.numChannels == 4;
    if (settings.invertLightLogo && hasAlpha) {
      double lumSum = 0;
      int opaqueCount = 0;
      int transparentCount = 0;
      for (final p in decoded) {
        final a = p.a.toInt();
        if (a < 20) {
          transparentCount++;
        } else if (a > 128) {
          final l = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b) / 255.0;
          lumSum += l;
          opaqueCount++;
        }
      }
      if (opaqueCount > 0 &&
          transparentCount > 0 &&
          (lumSum / opaqueCount) > 0.78) {
        autoInverted = true;
      }
    }

    // 2. Flatten ke latar putih (membalik warna objek bila logo putih transparan)
    final flattened = img.Image(width: decoded.width, height: decoded.height);
    for (var y = 0; y < decoded.height; y++) {
      for (var x = 0; x < decoded.width; x++) {
        final p = decoded.getPixel(x, y);
        final a = hasAlpha ? (p.a.toDouble() / 255.0) : 1.0;
        var r = p.r.toDouble();
        var g = p.g.toDouble();
        var b = p.b.toDouble();
        if (autoInverted) {
          r = 255.0 - r;
          g = 255.0 - g;
          b = 255.0 - b;
        }
        final outR = (r * a + 255.0 * (1.0 - a)).round().clamp(0, 255);
        final outG = (g * a + 255.0 * (1.0 - a)).round().clamp(0, 255);
        final outB = (b * a + 255.0 * (1.0 - a)).round().clamp(0, 255);
        flattened.setPixelRgb(x, y, outR, outG, outB);
      }
    }

    // 3. Resize non-uniform untuk koreksi aspek (mis. 120 dpi H x 72 dpi V)
    final resized = img.copyResize(
      flattened,
      width: targetW,
      height: targetH,
      interpolation: img.Interpolation.average,
    );

    // 4. Grayscale + brightness/contrast (default contrast +10 sesuai §9.6)
    final contrastFactor = (1.0 + settings.logoContrast / 100.0).clamp(0.4, 2.0);
    final brightOffset = settings.logoBrightness * 2.0;
    final gray = List<double>.filled(targetW * targetH, 255.0);
    for (var y = 0; y < targetH; y++) {
      for (var x = 0; x < targetW; x++) {
        final p = resized.getPixel(x, y);
        var l = 0.299 * p.r + 0.587 * p.g + 0.114 * p.b;
        l = ((l - 128.0) * contrastFactor) + 128.0 + brightOffset;
        gray[y * targetW + x] = l.clamp(0.0, 255.0);
      }
    }

    // 5. Dithering ke 1-bit (true = titik hitam)
    final bits = _dither(
      gray: gray,
      width: targetW,
      height: targetH,
      algo: settings.logoDither,
      ribbonSaver: quality.isRibbonSaver,
    );

    // 6. Mode Hemat Pita (densitas maksimal <= 50%)
    if (quality.isRibbonSaver) {
      for (var y = 0; y < targetH; y++) {
        for (var x = 0; x < targetW; x++) {
          final idx = y * targetW + x;
          if (bits[idx] && ((x + y) & 1) == 1) {
            bits[idx] = false;
          }
        }
      }
    }

    // 7. Adjacent-dot filter wajib untuk m=2 dan m=3 (§9.4)
    if (quality.filterAdjacentDots) {
      for (var y = 0; y < targetH; y++) {
        for (var x = 1; x < targetW; x++) {
          final idx = y * targetW + x;
          if (bits[idx] && bits[idx - 1]) {
            bits[idx] = false;
          }
        }
      }
    }

    // 8. Hitung kepadatan hitam & peringatan blok solid > 8mm x 8mm
    var blackCount = 0;
    for (final v in bits) {
      if (v) blackCount++;
    }
    final density = (blackCount / (targetW * targetH)) * 100.0;
    final hasSolidBlock = _detectLargeSolidBlock(
      bits: bits,
      width: targetW,
      height: targetH,
      dpiH: dpiH,
    );

    // 9. Pack kolom-demi-kolom per strip 8 dot (MSB = pin paling atas)
    final strips = <Uint8List>[];
    for (var y = 0; y < targetH; y += 8) {
      final strip = Uint8List(targetW);
      for (var x = 0; x < targetW; x++) {
        var colByte = 0;
        for (var k = 0; k < 8; k++) {
          if (bits[(y + k) * targetW + x]) {
            colByte |= 1 << (7 - k);
          }
        }
        strip[x] = colByte;
      }
      strips.add(strip);
    }

    // 10. Render preview PNG 1-bit berasio fisik akurat (agar WYSIWYG di layar!)
    final previewW = math.max(80, (settings.effectiveLogoWidthMm * 5).round());
    final previewH = math.max(32, (settings.effectiveLogoHeightMm * 5).round());
    final previewImg = img.Image(width: targetW, height: targetH);
    for (var y = 0; y < targetH; y++) {
      for (var x = 0; x < targetW; x++) {
        if (bits[y * targetW + x]) {
          previewImg.setPixelRgb(x, y, 20, 20, 20);
        } else {
          previewImg.setPixelRgb(x, y, 255, 255, 255);
        }
      }
    }
    final scaledPreview = img.copyResize(
      previewImg,
      width: previewW,
      height: previewH,
      interpolation: img.Interpolation.nearest,
    );
    final previewPng = Uint8List.fromList(img.encodePng(scaledPreview));

    final encoded = EncodedEscpLogo(
      cacheKey: cacheKey,
      escpMode: quality.escpMode,
      dpiHorizontal: dpiH,
      widthDots: targetW,
      heightDots: targetH,
      strips: strips,
      blackDensityPercent: density,
      hasSolidBlockWarning: hasSolidBlock,
      autoInverted: autoInverted,
      previewPngBytes: previewPng,
    );
    _cache[cacheKey] = encoded;
    return encoded;
  }

  static List<bool> _dither({
    required List<double> gray,
    required int width,
    required int height,
    required DotMatrixDitherAlgo algo,
    required bool ribbonSaver,
  }) {
    final buf = List<double>.from(gray);
    final out = List<bool>.filled(width * height, false);
    final thresholdVal = ribbonSaver ? 110.0 : 128.0;

    switch (algo) {
      case DotMatrixDitherAlgo.threshold:
        for (var i = 0; i < buf.length; i++) {
          out[i] = buf[i] < thresholdVal;
        }
      case DotMatrixDitherAlgo.bayer4x4:
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            final idx = y * width + x;
            final matrix = _bayer4x4[y & 3][x & 3];
            final bayerThresh = ((matrix + 0.5) / 16.0) * 255.0;
            final limit = ribbonSaver ? bayerThresh * 0.85 : bayerThresh;
            out[idx] = buf[idx] < limit;
          }
        }
      case DotMatrixDitherAlgo.floydSteinberg:
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            final idx = y * width + x;
            final oldPx = buf[idx];
            final isBlack = oldPx < thresholdVal;
            out[idx] = isBlack;
            final err = oldPx - (isBlack ? 0.0 : 255.0);
            if (x + 1 < width) buf[idx + 1] += err * (7.0 / 16.0);
            if (y + 1 < height) {
              if (x > 0) buf[idx + width - 1] += err * (3.0 / 16.0);
              buf[idx + width] += err * (5.0 / 16.0);
              if (x + 1 < width) buf[idx + width + 1] += err * (1.0 / 16.0);
            }
          }
        }
      case DotMatrixDitherAlgo.atkinson:
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < width; x++) {
            final idx = y * width + x;
            final oldPx = buf[idx];
            final isBlack = oldPx < thresholdVal;
            out[idx] = isBlack;
            final err = (oldPx - (isBlack ? 0.0 : 255.0)) / 8.0;
            if (x + 1 < width) buf[idx + 1] += err;
            if (x + 2 < width) buf[idx + 2] += err;
            if (y + 1 < height) {
              if (x > 0) buf[idx + width - 1] += err;
              buf[idx + width] += err;
              if (x + 1 < width) buf[idx + width + 1] += err;
            }
            if (y + 2 < height) {
              buf[idx + 2 * width] += err;
            }
          }
        }
    }
    return out;
  }

  static bool _detectLargeSolidBlock({
    required List<bool> bits,
    required int width,
    required int height,
    required int dpiH,
  }) {
    final blockW = (8.0 / 25.4 * dpiH).round().clamp(4, width);
    final blockH = (8.0 / 25.4 * 72.0).round().clamp(4, height);
    if (width < blockW || height < blockH) return false;

    for (var y = 0; y <= height - blockH; y += 4) {
      for (var x = 0; x <= width - blockW; x += 4) {
        var solid = 0;
        final total = blockW * blockH;
        for (var dy = 0; dy < blockH; dy++) {
          final rowOffset = (y + dy) * width;
          for (var dx = 0; dx < blockW; dx++) {
            if (bits[rowOffset + x + dx]) solid++;
          }
        }
        if (solid / total > 0.92) return true;
      }
    }
    return false;
  }
}
