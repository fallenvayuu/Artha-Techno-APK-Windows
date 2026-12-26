import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../utils/platform_info.dart';

typedef _PlaySoundWNative = ffi.Int32 Function(
  ffi.Pointer<Utf16> pszSound,
  ffi.Pointer<ffi.Void> hmod,
  ffi.Uint32 fdwSound,
);
typedef _PlaySoundWDart = int Function(
  ffi.Pointer<Utf16> pszSound,
  ffi.Pointer<ffi.Void> hmod,
  int fdwSound,
);

/// Memutar suara alarm bahaya secara berulang (loop) di Windows
/// memakai Win32 API `PlaySoundW` (`winmm.dll`) tanpa plugin audio C++ berat.
class WindowsAlarmSoundService {
  WindowsAlarmSoundService._();

  static final WindowsAlarmSoundService instance = WindowsAlarmSoundService._();

  static const String _assetPath = 'assets/sounds/alarm_danger.wav';
  static const String _cachedFileName = 'artha_techno_alarm_danger_v1.wav';

  // Win32 PlaySound flags
  static const int _sndAsync = 0x0001;
  static const int _sndNodefault = 0x0002;
  static const int _sndLoop = 0x0008;
  static const int _sndFilename = 0x00020000;

  _PlaySoundWDart? _playSound;
  String? _wavFilePath;
  bool _isPlaying = false;

  bool get isPlaying => _isPlaying;

  void _ensureWinmmLoaded() {
    if (_playSound != null) return;
    final lib = ffi.DynamicLibrary.open('winmm.dll');
    _playSound = lib
        .lookup<ffi.NativeFunction<_PlaySoundWNative>>('PlaySoundW')
        .asFunction<_PlaySoundWDart>();
  }

  Future<String?> _ensureWavExtracted() async {
    if (_wavFilePath != null && await File(_wavFilePath!).exists()) {
      return _wavFilePath;
    }
    try {
      final supportDir = await getApplicationSupportDirectory();
      final outFile = File(p.join(supportDir.path, _cachedFileName));
      if (!await outFile.exists()) {
        final data = await rootBundle.load(_assetPath);
        await outFile.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true,
        );
      }
      _wavFilePath = outFile.path;
      return _wavFilePath;
    } catch (e) {
      debugPrint('Gagal mengekstrak audio alarm Windows: $e');
      return null;
    }
  }

  /// Mulai memutar sirene alarm secara berulang hingga [stop] dipanggil.
  Future<void> startLoop() async {
    if (!PlatformInfo.isWindowsRuntime) return;
    if (_isPlaying) return;

    final wavPath = await _ensureWavExtracted();
    if (wavPath == null) return;

    try {
      _ensureWinmmLoaded();
      final pathPtr = wavPath.toNativeUtf16();
      try {
        final res = _playSound!(
          pathPtr,
          ffi.nullptr,
          _sndFilename | _sndAsync | _sndLoop | _sndNodefault,
        );
        _isPlaying = res != 0;
      } finally {
        calloc.free(pathPtr);
      }
    } catch (e) {
      debugPrint('Gagal memutar PlaySoundW: $e');
    }
  }

  /// Hentikan suara alarm yang sedang berbunyi.
  void stop() {
    if (!PlatformInfo.isWindowsRuntime) return;
    if (!_isPlaying && _playSound == null) return;
    try {
      _ensureWinmmLoaded();
      _playSound!(ffi.nullptr, ffi.nullptr, 0);
    } catch (e) {
      debugPrint('Gagal menghentikan PlaySoundW: $e');
    } finally {
      _isPlaying = false;
    }
  }
}
