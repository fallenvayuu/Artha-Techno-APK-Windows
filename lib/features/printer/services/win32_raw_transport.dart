import 'dart:ffi' as ffi;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import '../../../core/utils/platform_info.dart';
import '../models/printer_models.dart';

/// Exception khusus komunikasi printer Windows (USB Spooler / Bluetooth COM).
class PrinterTransportException implements Exception {
  const PrinterTransportException(
    this.message, {
    this.errorCode,
    this.isAccessDenied = false,
    this.isTimeout = false,
  });

  final String message;
  final int? errorCode;
  final bool isAccessDenied;
  final bool isTimeout;

  @override
  String toString() => message;
}

// ======================= Win32 Struct Layouts =======================

final class _DocInfo1W extends ffi.Struct {
  external ffi.Pointer<Utf16> pDocName;
  external ffi.Pointer<Utf16> pOutputFile;
  external ffi.Pointer<Utf16> pDatatype;
}

final class _PrinterInfo2W extends ffi.Struct {
  external ffi.Pointer<Utf16> pServerName;
  external ffi.Pointer<Utf16> pPrinterName;
  external ffi.Pointer<Utf16> pShareName;
  external ffi.Pointer<Utf16> pPortName;
  external ffi.Pointer<Utf16> pDriverName;
  external ffi.Pointer<Utf16> pComment;
  external ffi.Pointer<Utf16> pLocation;
  external ffi.Pointer<ffi.Void> pDevMode;
  external ffi.Pointer<Utf16> pSepFile;
  external ffi.Pointer<Utf16> pPrintProcessor;
  external ffi.Pointer<Utf16> pDatatype;
  external ffi.Pointer<Utf16> pParameters;
  external ffi.Pointer<ffi.Void> pSecurityDescriptor;
  @ffi.Uint32()
  external int attributes;
  @ffi.Uint32()
  external int priority;
  @ffi.Uint32()
  external int defaultPriority;
  @ffi.Uint32()
  external int startTime;
  @ffi.Uint32()
  external int untilTime;
  @ffi.Uint32()
  external int status;
  @ffi.Uint32()
  external int cJobs;
  @ffi.Uint32()
  external int averagePPM;
}

final class _CommTimeouts extends ffi.Struct {
  @ffi.Uint32()
  external int readIntervalTimeout;
  @ffi.Uint32()
  external int readTotalTimeoutMultiplier;
  @ffi.Uint32()
  external int readTotalTimeoutConstant;
  @ffi.Uint32()
  external int writeTotalTimeoutMultiplier;
  @ffi.Uint32()
  external int writeTotalTimeoutConstant;
}

final class _Dcb extends ffi.Struct {
  @ffi.Uint32()
  external int dcbLength;
  @ffi.Uint32()
  external int baudRate;
  @ffi.Uint32()
  external int flags; // bit 0 = fBinary
  @ffi.Uint16()
  external int wReserved;
  @ffi.Uint16()
  external int xonLim;
  @ffi.Uint16()
  external int xoffLim;
  @ffi.Uint8()
  external int byteSize;
  @ffi.Uint8()
  external int parity;
  @ffi.Uint8()
  external int stopBits;
  @ffi.Int8()
  external int xonChar;
  @ffi.Int8()
  external int xoffChar;
  @ffi.Int8()
  external int errorChar;
  @ffi.Int8()
  external int eofChar;
  @ffi.Int8()
  external int evtChar;
  @ffi.Uint16()
  external int wReserved1;
}

// ======================= Win32 Typedefs =======================

// winspool.drv
typedef _EnumPrintersWNative = ffi.Int32 Function(
  ffi.Uint32 flags,
  ffi.Pointer<Utf16> name,
  ffi.Uint32 level,
  ffi.Pointer<ffi.Uint8> pPrinterEnum,
  ffi.Uint32 cbBuf,
  ffi.Pointer<ffi.Uint32> pcbNeeded,
  ffi.Pointer<ffi.Uint32> pcReturned,
);
typedef _EnumPrintersWDart = int Function(
  int flags,
  ffi.Pointer<Utf16> name,
  int level,
  ffi.Pointer<ffi.Uint8> pPrinterEnum,
  int cbBuf,
  ffi.Pointer<ffi.Uint32> pcbNeeded,
  ffi.Pointer<ffi.Uint32> pcReturned,
);

typedef _OpenPrinterWNative = ffi.Int32 Function(
  ffi.Pointer<Utf16> pPrinterName,
  ffi.Pointer<ffi.IntPtr> phPrinter,
  ffi.Pointer<ffi.Void> pDefault,
);
typedef _OpenPrinterWDart = int Function(
  ffi.Pointer<Utf16> pPrinterName,
  ffi.Pointer<ffi.IntPtr> phPrinter,
  ffi.Pointer<ffi.Void> pDefault,
);

typedef _ClosePrinterNative = ffi.Int32 Function(ffi.IntPtr hPrinter);
typedef _ClosePrinterDart = int Function(int hPrinter);

typedef _StartDocPrinterWNative = ffi.Uint32 Function(
  ffi.IntPtr hPrinter,
  ffi.Uint32 level,
  ffi.Pointer<_DocInfo1W> pDocInfo,
);
typedef _StartDocPrinterWDart = int Function(
  int hPrinter,
  int level,
  ffi.Pointer<_DocInfo1W> pDocInfo,
);

typedef _EndDocPrinterNative = ffi.Int32 Function(ffi.IntPtr hPrinter);
typedef _EndDocPrinterDart = int Function(int hPrinter);

typedef _StartPagePrinterNative = ffi.Int32 Function(ffi.IntPtr hPrinter);
typedef _StartPagePrinterDart = int Function(int hPrinter);

typedef _EndPagePrinterNative = ffi.Int32 Function(ffi.IntPtr hPrinter);
typedef _EndPagePrinterDart = int Function(int hPrinter);

typedef _WritePrinterNative = ffi.Int32 Function(
  ffi.IntPtr hPrinter,
  ffi.Pointer<ffi.Uint8> pBuf,
  ffi.Uint32 cbBuf,
  ffi.Pointer<ffi.Uint32> pcWritten,
);
typedef _WritePrinterDart = int Function(
  int hPrinter,
  ffi.Pointer<ffi.Uint8> pBuf,
  int cbBuf,
  ffi.Pointer<ffi.Uint32> pcWritten,
);

// kernel32.dll
typedef _CreateFileWNative = ffi.IntPtr Function(
  ffi.Pointer<Utf16> lpFileName,
  ffi.Uint32 dwDesiredAccess,
  ffi.Uint32 dwShareMode,
  ffi.Pointer<ffi.Void> lpSecurityAttributes,
  ffi.Uint32 dwCreationDisposition,
  ffi.Uint32 dwFlagsAndAttributes,
  ffi.IntPtr hTemplateFile,
);
typedef _CreateFileWDart = int Function(
  ffi.Pointer<Utf16> lpFileName,
  int dwDesiredAccess,
  int dwShareMode,
  ffi.Pointer<ffi.Void> lpSecurityAttributes,
  int dwCreationDisposition,
  int dwFlagsAndAttributes,
  int hTemplateFile,
);

typedef _GetCommStateNative = ffi.Int32 Function(
  ffi.IntPtr hFile,
  ffi.Pointer<_Dcb> lpDcb,
);
typedef _GetCommStateDart = int Function(int hFile, ffi.Pointer<_Dcb> lpDcb);

typedef _SetCommStateNative = ffi.Int32 Function(
  ffi.IntPtr hFile,
  ffi.Pointer<_Dcb> lpDcb,
);
typedef _SetCommStateDart = int Function(int hFile, ffi.Pointer<_Dcb> lpDcb);

typedef _SetCommTimeoutsNative = ffi.Int32 Function(
  ffi.IntPtr hFile,
  ffi.Pointer<_CommTimeouts> lpCommTimeouts,
);
typedef _SetCommTimeoutsDart = int Function(
  int hFile,
  ffi.Pointer<_CommTimeouts> lpCommTimeouts,
);

typedef _WriteFileNative = ffi.Int32 Function(
  ffi.IntPtr hFile,
  ffi.Pointer<ffi.Uint8> lpBuffer,
  ffi.Uint32 nNumberOfBytesToWrite,
  ffi.Pointer<ffi.Uint32> lpNumberOfBytesWritten,
  ffi.Pointer<ffi.Void> lpOverlapped,
);
typedef _WriteFileDart = int Function(
  int hFile,
  ffi.Pointer<ffi.Uint8> lpBuffer,
  int nNumberOfBytesToWrite,
  ffi.Pointer<ffi.Uint32> lpNumberOfBytesWritten,
  ffi.Pointer<ffi.Void> lpOverlapped,
);

typedef _FlushFileBuffersNative = ffi.Int32 Function(ffi.IntPtr hFile);
typedef _FlushFileBuffersDart = int Function(int hFile);

typedef _CloseHandleNative = ffi.Int32 Function(ffi.IntPtr hObject);
typedef _CloseHandleDart = int Function(int hObject);

typedef _GetLastErrorNative = ffi.Uint32 Function();
typedef _GetLastErrorDart = int Function();

// advapi32.dll (silent registry enumeration for COM ports)
typedef _RegOpenKeyExWNative = ffi.Int32 Function(
  ffi.IntPtr hKey,
  ffi.Pointer<Utf16> lpSubKey,
  ffi.Uint32 ulOptions,
  ffi.Uint32 samDesired,
  ffi.Pointer<ffi.IntPtr> phkResult,
);
typedef _RegOpenKeyExWDart = int Function(
  int hKey,
  ffi.Pointer<Utf16> lpSubKey,
  int ulOptions,
  int samDesired,
  ffi.Pointer<ffi.IntPtr> phkResult,
);

typedef _RegEnumValueWNative = ffi.Int32 Function(
  ffi.IntPtr hKey,
  ffi.Uint32 dwIndex,
  ffi.Pointer<Utf16> lpValueName,
  ffi.Pointer<ffi.Uint32> lpcchValueName,
  ffi.Pointer<ffi.Uint32> lpReserved,
  ffi.Pointer<ffi.Uint32> lpType,
  ffi.Pointer<ffi.Uint8> lpData,
  ffi.Pointer<ffi.Uint32> lpcbData,
);
typedef _RegEnumValueWDart = int Function(
  int hKey,
  int dwIndex,
  ffi.Pointer<Utf16> lpValueName,
  ffi.Pointer<ffi.Uint32> lpcchValueName,
  ffi.Pointer<ffi.Uint32> lpReserved,
  ffi.Pointer<ffi.Uint32> lpType,
  ffi.Pointer<ffi.Uint8> lpData,
  ffi.Pointer<ffi.Uint32> lpcbData,
);

typedef _RegCloseKeyNative = ffi.Int32 Function(ffi.IntPtr hKey);
typedef _RegCloseKeyDart = int Function(int hKey);

/// Transport RAW langsung ke Windows tanpa dialog print & tanpa jendela CMD:
/// - **USB**: Windows Print Spooler (`winspool.drv`) dengan datatype `RAW`.
/// - **Bluetooth**: Outgoing Virtual COM Port (`kernel32.dll` `CreateFileW` + `COMMTIMEOUTS`).
/// - **Scan COM Port**: Registry `HKLM\HARDWARE\DEVICEMAP\SERIALCOMM` (`advapi32.dll`).
class Win32RawTransport {
  Win32RawTransport._();

  static final Win32RawTransport instance = Win32RawTransport._();

  static const int _printerEnumLocal = 0x00000002;
  static const int _printerEnumConnections = 0x00000004;
  static const int _genericWrite = 0x40000000;
  static const int _genericRead = 0x80000000;
  static const int _openExisting = 3;
  static const int _invalidHandleValue = -1;
  static const int _errorAccessDenied = 5;
  static const int _errorSemTimeout = 121;
  static const int _errorNoMoreItems = 259;
  static const int _hkeyLocalMachine = 0x80000002;
  static const int _keyRead = 0x20019;
  static const int _regSz = 1;

  int? _activeComHandle;

  /// Membaca seluruh printer Windows via `EnumPrintersW` (Level 2).
  List<UsbPrinterInfo> enumPrinters() {
    if (!PlatformInfo.isWindowsRuntime) return const [];

    final winspool = ffi.DynamicLibrary.open('winspool.drv');
    final enumPrintersFn = winspool
        .lookup<ffi.NativeFunction<_EnumPrintersWNative>>('EnumPrintersW')
        .asFunction<_EnumPrintersWDart>();

    const flags = _printerEnumLocal | _printerEnumConnections;
    final neededPtr = calloc<ffi.Uint32>();
    final returnedPtr = calloc<ffi.Uint32>();
    ffi.Pointer<ffi.Uint8>? buffer;

    try {
      enumPrintersFn(
        flags,
        ffi.nullptr,
        2,
        ffi.nullptr,
        0,
        neededPtr,
        returnedPtr,
      );
      final needed = neededPtr.value;
      if (needed == 0) return const [];

      buffer = calloc<ffi.Uint8>(needed);
      final ok = enumPrintersFn(
        flags,
        ffi.nullptr,
        2,
        buffer,
        needed,
        neededPtr,
        returnedPtr,
      );
      if (ok == 0) return const [];

      final count = returnedPtr.value;
      final infos = buffer.cast<_PrinterInfo2W>();
      final result = <UsbPrinterInfo>[];

      for (var i = 0; i < count; i++) {
        final item = infos[i];
        final name =
            item.pPrinterName == ffi.nullptr ? '' : item.pPrinterName.toDartString();
        if (name.isEmpty) continue;
        final port =
            item.pPortName == ffi.nullptr ? '' : item.pPortName.toDartString();
        final driver =
            item.pDriverName == ffi.nullptr ? '' : item.pDriverName.toDartString();
        result.add(
          UsbPrinterInfo(
            name: name,
            portName: port,
            driverName: driver,
            statusFlags: item.status,
            attributes: item.attributes,
          ),
        );
      }

      // Prioritaskan Kassen / USB di urutan teratas.
      result.sort((a, b) {
        if (a.isLikelyKassen != b.isLikelyKassen) {
          return a.isLikelyKassen ? -1 : 1;
        }
        if (a.isUsbPort != b.isUsbPort) {
          return a.isUsbPort ? -1 : 1;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
      return result;
    } finally {
      if (buffer != null) calloc.free(buffer);
      calloc.free(neededPtr);
      calloc.free(returnedPtr);
    }
  }

  /// Mengirim payload RAW (TSPL atau ESC/P) langsung ke Windows Print Spooler (`winspool.drv`).
  /// Jika [chunkSize] > 0 (mis. 4096 byte untuk buffer Epson LX-300+II), data dikirim bertahap.
  void sendRawToUsbPrinter({
    required String printerName,
    required Uint8List bytes,
    String documentName = 'CV Artha Techno Receipt',
    int chunkSize = 0,
  }) {
    if (!PlatformInfo.isWindowsRuntime) {
      throw const PrinterTransportException(
        'Cetak USB Print Spooler hanya tersedia di Windows.',
      );
    }

    final winspool = ffi.DynamicLibrary.open('winspool.drv');
    final kernel32 = ffi.DynamicLibrary.open('kernel32.dll');
    final openPrinter = winspool
        .lookup<ffi.NativeFunction<_OpenPrinterWNative>>('OpenPrinterW')
        .asFunction<_OpenPrinterWDart>();
    final closePrinter = winspool
        .lookup<ffi.NativeFunction<_ClosePrinterNative>>('ClosePrinter')
        .asFunction<_ClosePrinterDart>();
    final startDoc = winspool
        .lookup<ffi.NativeFunction<_StartDocPrinterWNative>>('StartDocPrinterW')
        .asFunction<_StartDocPrinterWDart>();
    final endDoc = winspool
        .lookup<ffi.NativeFunction<_EndDocPrinterNative>>('EndDocPrinter')
        .asFunction<_EndDocPrinterDart>();
    final startPage = winspool
        .lookup<ffi.NativeFunction<_StartPagePrinterNative>>('StartPagePrinter')
        .asFunction<_StartPagePrinterDart>();
    final endPage = winspool
        .lookup<ffi.NativeFunction<_EndPagePrinterNative>>('EndPagePrinter')
        .asFunction<_EndPagePrinterDart>();
    final writePrinter = winspool
        .lookup<ffi.NativeFunction<_WritePrinterNative>>('WritePrinter')
        .asFunction<_WritePrinterDart>();
    final getLastError = kernel32
        .lookup<ffi.NativeFunction<_GetLastErrorNative>>('GetLastError')
        .asFunction<_GetLastErrorDart>();

    final namePtr = printerName.toNativeUtf16();
    final handlePtr = calloc<ffi.IntPtr>();
    final docNamePtr = documentName.toNativeUtf16();
    final datatypePtr = 'RAW'.toNativeUtf16();
    final docInfoPtr = calloc<_DocInfo1W>();
    final dataPtr = calloc<ffi.Uint8>(bytes.length);
    final writtenPtr = calloc<ffi.Uint32>();

    var docStarted = false;
    var pageStarted = false;
    var hPrinter = 0;

    try {
      if (openPrinter(namePtr, handlePtr, ffi.nullptr) == 0) {
        final code = getLastError();
        throw PrinterTransportException(
          'Gagal membuka printer USB "$printerName" (Win32 error $code).',
          errorCode: code,
        );
      }
      hPrinter = handlePtr.value;

      docInfoPtr.ref
        ..pDocName = docNamePtr
        ..pOutputFile = ffi.nullptr
        ..pDatatype = datatypePtr;

      if (startDoc(hPrinter, 1, docInfoPtr) == 0) {
        final code = getLastError();
        throw PrinterTransportException(
          'Gagal memulai dokumen RAW pada "$printerName" (Win32 error $code).',
          errorCode: code,
        );
      }
      docStarted = true;

      if (startPage(hPrinter) == 0) {
        final code = getLastError();
        throw PrinterTransportException(
          'Gagal memulai halaman RAW pada "$printerName" (Win32 error $code).',
          errorCode: code,
        );
      }
      pageStarted = true;

      dataPtr.asTypedList(bytes.length).setAll(0, bytes);
      if (chunkSize > 0 && bytes.length > chunkSize) {
        var offset = 0;
        while (offset < bytes.length) {
          final remaining = bytes.length - offset;
          final toWrite = remaining > chunkSize ? chunkSize : remaining;
          final slicePtr = dataPtr + offset;
          if (writePrinter(hPrinter, slicePtr, toWrite, writtenPtr) == 0 ||
              writtenPtr.value < toWrite) {
            final code = getLastError();
            throw PrinterTransportException(
              'Gagal menulis chunk ke "$printerName" ($offset + ${writtenPtr.value}/${bytes.length}, error $code).',
              errorCode: code,
            );
          }
          offset += toWrite;
        }
      } else {
        if (writePrinter(hPrinter, dataPtr, bytes.length, writtenPtr) == 0 ||
            writtenPtr.value < bytes.length) {
          final code = getLastError();
          throw PrinterTransportException(
            'Gagal menulis seluruh byte ke "$printerName" (${writtenPtr.value}/${bytes.length}, error $code).',
            errorCode: code,
          );
        }
      }
    } finally {
      if (pageStarted && hPrinter != 0) {
        endPage(hPrinter);
      }
      if (docStarted && hPrinter != 0) {
        endDoc(hPrinter);
      }
      if (hPrinter != 0) {
        closePrinter(hPrinter);
      }
      calloc.free(writtenPtr);
      calloc.free(dataPtr);
      calloc.free(docInfoPtr);
      calloc.free(datatypePtr);
      calloc.free(docNamePtr);
      calloc.free(handlePtr);
      calloc.free(namePtr);
    }
  }

  /// Memindai seluruh Serial COM Port aktif di Windows secara senyap (tanpa CMD).
  List<ComPortInfo> listActiveComPorts() {
    if (!PlatformInfo.isWindowsRuntime) return const [];

    final advapi32 = ffi.DynamicLibrary.open('advapi32.dll');
    final regOpen = advapi32
        .lookup<ffi.NativeFunction<_RegOpenKeyExWNative>>('RegOpenKeyExW')
        .asFunction<_RegOpenKeyExWDart>();
    final regEnum = advapi32
        .lookup<ffi.NativeFunction<_RegEnumValueWNative>>('RegEnumValueW')
        .asFunction<_RegEnumValueWDart>();
    final regClose = advapi32
        .lookup<ffi.NativeFunction<_RegCloseKeyNative>>('RegCloseKey')
        .asFunction<_RegCloseKeyDart>();

    final subKeyPtr = r'HARDWARE\DEVICEMAP\SERIALCOMM'.toNativeUtf16();
    final hKeyPtr = calloc<ffi.IntPtr>();
    final valueNameBuf = calloc<ffi.Uint16>(256).cast<Utf16>();
    final valueNameLen = calloc<ffi.Uint32>();
    final typePtr = calloc<ffi.Uint32>();
    final dataBuf = calloc<ffi.Uint8>(512);
    final dataLen = calloc<ffi.Uint32>();
    final ports = <ComPortInfo>[];

    try {
      final openStatus = regOpen(
        _hkeyLocalMachine,
        subKeyPtr,
        0,
        _keyRead,
        hKeyPtr,
      );
      if (openStatus != 0) return const [];

      var index = 0;
      while (true) {
        valueNameLen.value = 256;
        dataLen.value = 512;
        final status = regEnum(
          hKeyPtr.value,
          index,
          valueNameBuf,
          valueNameLen,
          ffi.nullptr,
          typePtr,
          dataBuf,
          dataLen,
        );
        if (status == _errorNoMoreItems) break;
        if (status == 0 && typePtr.value == _regSz) {
          final devicePath = valueNameBuf.toDartString();
          final portName = dataBuf.cast<Utf16>().toDartString().trim();
          if (portName.toUpperCase().startsWith('COM')) {
            final lowerDev = devicePath.toLowerCase();
            final isBt = lowerDev.contains('bth') ||
                lowerDev.contains('rfcomm') ||
                lowerDev.contains('bluetooth');
            ports.add(
              ComPortInfo(
                portName: portName.toUpperCase(),
                devicePath: devicePath,
                friendlyName:
                    isBt ? 'Bluetooth Virtual COM (SPP)' : devicePath,
                isLikelyBluetooth: isBt,
              ),
            );
          }
        }
        index++;
      }

      ports.sort((a, b) {
        if (a.isLikelyBluetooth != b.isLikelyBluetooth) {
          return a.isLikelyBluetooth ? -1 : 1;
        }
        return a.portNumber.compareTo(b.portNumber);
      });
      return ports;
    } finally {
      if (hKeyPtr.value != 0) {
        regClose(hKeyPtr.value);
      }
      calloc.free(dataLen);
      calloc.free(dataBuf);
      calloc.free(typePtr);
      calloc.free(valueNameLen);
      calloc.free(valueNameBuf);
      calloc.free(hKeyPtr);
      calloc.free(subKeyPtr);
    }
  }

  /// Mengirim payload RAW ke port paralel langsung (`\\.\LPT1`, `LPT2`, dll.)
  /// secara bertahap (default chunk 4 KB) dengan `CloseHandle` di `finally`.
  void sendRawToParallelPort({
    required String portName,
    required Uint8List bytes,
    int chunkSize = 4096,
    int timeoutMs = 5000,
  }) {
    if (!PlatformInfo.isWindowsRuntime) {
      throw const PrinterTransportException(
        'Cetak langsung Parallel LPT hanya tersedia di Windows.',
      );
    }

    final kernel32 = ffi.DynamicLibrary.open('kernel32.dll');
    final createFile = kernel32
        .lookup<ffi.NativeFunction<_CreateFileWNative>>('CreateFileW')
        .asFunction<_CreateFileWDart>();
    final setCommTimeouts = kernel32
        .lookup<ffi.NativeFunction<_SetCommTimeoutsNative>>('SetCommTimeouts')
        .asFunction<_SetCommTimeoutsDart>();
    final writeFile = kernel32
        .lookup<ffi.NativeFunction<_WriteFileNative>>('WriteFile')
        .asFunction<_WriteFileDart>();
    final closeHandle = kernel32
        .lookup<ffi.NativeFunction<_CloseHandleNative>>('CloseHandle')
        .asFunction<_CloseHandleDart>();
    final getLastError = kernel32
        .lookup<ffi.NativeFunction<_GetLastErrorNative>>('GetLastError')
        .asFunction<_GetLastErrorDart>();

    final cleanPort = portName.trim().toUpperCase().replaceAll(':', '');
    final canonical =
        cleanPort.startsWith(r'\\.\') ? cleanPort : '\\\\.\\$cleanPort';
    final pathPtr = canonical.toNativeUtf16();
    final timeoutsPtr = calloc<_CommTimeouts>();
    final dataPtr = calloc<ffi.Uint8>(bytes.length);
    final writtenPtr = calloc<ffi.Uint32>();
    var handle = _invalidHandleValue;

    try {
      handle = createFile(
        pathPtr,
        _genericWrite,
        0,
        ffi.nullptr,
        _openExisting,
        0,
        0,
      );
      if (handle == _invalidHandleValue || handle == 0) {
        final code = getLastError();
        throw PrinterTransportException(
          code == _errorAccessDenied
              ? 'Port $cleanPort sedang digunakan (Access Denied / error 5).'
              : 'Gagal membuka port paralel $cleanPort (Win32 error $code).',
          errorCode: code,
          isAccessDenied: code == _errorAccessDenied,
        );
      }

      timeoutsPtr.ref
        ..readIntervalTimeout = 0
        ..readTotalTimeoutMultiplier = 0
        ..readTotalTimeoutConstant = 0
        ..writeTotalTimeoutMultiplier = 0
        ..writeTotalTimeoutConstant = timeoutMs;
      setCommTimeouts(handle, timeoutsPtr);

      dataPtr.asTypedList(bytes.length).setAll(0, bytes);
      var offset = 0;
      final step = chunkSize > 0 ? chunkSize : bytes.length;
      while (offset < bytes.length) {
        final remaining = bytes.length - offset;
        final toWrite = remaining > step ? step : remaining;
        final ok = writeFile(
          handle,
          dataPtr + offset,
          toWrite,
          writtenPtr,
          ffi.nullptr,
        );
        if (ok == 0 || writtenPtr.value < toWrite) {
          final code = getLastError();
          throw PrinterTransportException(
            'Gagal menulis ke port paralel $cleanPort ($offset + ${writtenPtr.value}/${bytes.length}, error $code).',
            errorCode: code,
            isTimeout: code == _errorSemTimeout || writtenPtr.value < toWrite,
          );
        }
        offset += toWrite;
      }
    } finally {
      if (handle != _invalidHandleValue && handle != 0) {
        closeHandle(handle);
      }
      calloc.free(writtenPtr);
      calloc.free(dataPtr);
      calloc.free(timeoutsPtr);
      calloc.free(pathPtr);
    }
  }

  /// Mengirim payload RAW (TSPL atau ESC/P) ke Outgoing Virtual COM Port (`\\.\COMx`)
  /// dengan batas timeout koneksi/tulis & pembersihan handle (`CloseHandle`) di `finally`.
  void sendRawToComPort({
    required String portName,
    required Uint8List bytes,
    int baudRate = 9600,
    int dataBits = 8,
    int parity = 0, // 0=NONE, 1=ODD, 2=EVEN
    int stopBits = 0, // 0=1 stop bit, 2=2 stop bits
    String flowControl = 'none', // none | xon_xoff | dtr
    int chunkSize = 0,
    int timeoutMs = 2000,
  }) {
    if (!PlatformInfo.isWindowsRuntime) {
      throw const PrinterTransportException(
        'Cetak Bluetooth COM Port hanya tersedia di Windows.',
      );
    }

    final kernel32 = ffi.DynamicLibrary.open('kernel32.dll');
    final createFile = kernel32
        .lookup<ffi.NativeFunction<_CreateFileWNative>>('CreateFileW')
        .asFunction<_CreateFileWDart>();
    final getCommState = kernel32
        .lookup<ffi.NativeFunction<_GetCommStateNative>>('GetCommState')
        .asFunction<_GetCommStateDart>();
    final setCommState = kernel32
        .lookup<ffi.NativeFunction<_SetCommStateNative>>('SetCommState')
        .asFunction<_SetCommStateDart>();
    final setCommTimeouts = kernel32
        .lookup<ffi.NativeFunction<_SetCommTimeoutsNative>>('SetCommTimeouts')
        .asFunction<_SetCommTimeoutsDart>();
    final writeFile = kernel32
        .lookup<ffi.NativeFunction<_WriteFileNative>>('WriteFile')
        .asFunction<_WriteFileDart>();
    final flushBuffers = kernel32
        .lookup<ffi.NativeFunction<_FlushFileBuffersNative>>('FlushFileBuffers')
        .asFunction<_FlushFileBuffersDart>();
    final closeHandle = kernel32
        .lookup<ffi.NativeFunction<_CloseHandleNative>>('CloseHandle')
        .asFunction<_CloseHandleDart>();
    final getLastError = kernel32
        .lookup<ffi.NativeFunction<_GetLastErrorNative>>('GetLastError')
        .asFunction<_GetLastErrorDart>();

    final canonical = portName.trim().toUpperCase().startsWith(r'\\.\')
        ? portName.trim()
        : '\\\\.\\${portName.trim().toUpperCase()}';
    final pathPtr = canonical.toNativeUtf16();
    final dcbPtr = calloc<_Dcb>();
    final timeoutsPtr = calloc<_CommTimeouts>();
    final dataPtr = calloc<ffi.Uint8>(bytes.length);
    final writtenPtr = calloc<ffi.Uint32>();
    var handle = _invalidHandleValue;

    try {
      handle = createFile(
        pathPtr,
        _genericRead | _genericWrite,
        0,
        ffi.nullptr,
        _openExisting,
        0,
        0,
      );
      if (handle == _invalidHandleValue || handle == 0) {
        final code = getLastError();
        final accessDenied = code == _errorAccessDenied;
        final isTimeout = code == _errorSemTimeout;
        throw PrinterTransportException(
          accessDenied
              ? 'Port $portName sedang digunakan (Access Denied / error 5).'
              : 'Gagal membuka port $portName (Win32 error $code).',
          errorCode: code,
          isAccessDenied: accessDenied,
          isTimeout: isTimeout,
        );
      }
      _activeComHandle = handle;

      dcbPtr.ref.dcbLength = ffi.sizeOf<_Dcb>();
      if (getCommState(handle, dcbPtr) != 0) {
        // fBinary (bit 0) selalu 1; fOutX (bit 8) & fInX (bit 9) untuk XON/XOFF;
        // fDtrControl=ENABLE (bit 4) untuk DTR/DSR.
        var flags = (dcbPtr.ref.flags | 0x0001) & ~((1 << 8) | (1 << 9) | (3 << 4));
        if (flowControl == 'xon_xoff') {
          flags |= (1 << 8) | (1 << 9);
        } else if (flowControl == 'dtr') {
          flags |= (1 << 4) | (1 << 3); // DTR ENABLE + fOutxDsrFlow
        }
        dcbPtr.ref
          ..baudRate = baudRate
          ..byteSize = dataBits
          ..parity = parity
          ..stopBits = stopBits
          ..flags = flags;
        setCommState(handle, dcbPtr);
      }

      timeoutsPtr.ref
        ..readIntervalTimeout = 50
        ..readTotalTimeoutMultiplier = 0
        ..readTotalTimeoutConstant = timeoutMs
        ..writeTotalTimeoutMultiplier = 0
        ..writeTotalTimeoutConstant = timeoutMs;
      setCommTimeouts(handle, timeoutsPtr);

      dataPtr.asTypedList(bytes.length).setAll(0, bytes);
      if (chunkSize > 0 && bytes.length > chunkSize) {
        var offset = 0;
        while (offset < bytes.length) {
          final remaining = bytes.length - offset;
          final toWrite = remaining > chunkSize ? chunkSize : remaining;
          final ok = writeFile(
            handle,
            dataPtr + offset,
            toWrite,
            writtenPtr,
            ffi.nullptr,
          );
          if (ok == 0 || writtenPtr.value < toWrite) {
            final code = getLastError();
            final isTimeout =
                code == _errorSemTimeout || writtenPtr.value < toWrite;
            throw PrinterTransportException(
              isTimeout
                  ? 'Timeout menulis ke port $portName ($offset + ${writtenPtr.value}/${bytes.length}).'
                  : 'Gagal menulis ke port $portName (Win32 error $code).',
              errorCode: code,
              isTimeout: isTimeout,
            );
          }
          offset += toWrite;
        }
      } else {
        final ok =
            writeFile(handle, dataPtr, bytes.length, writtenPtr, ffi.nullptr);
        if (ok == 0 || writtenPtr.value < bytes.length) {
          final code = getLastError();
          final isTimeout =
              code == _errorSemTimeout || writtenPtr.value < bytes.length;
          throw PrinterTransportException(
            isTimeout
                ? 'Timeout menulis ke port Bluetooth $portName (${writtenPtr.value}/${bytes.length}).'
                : 'Gagal menulis ke port $portName (Win32 error $code).',
            errorCode: code,
            isTimeout: isTimeout,
          );
        }
      }
      flushBuffers(handle);
    } finally {
      if (handle != _invalidHandleValue && handle != 0) {
        closeHandle(handle);
        if (_activeComHandle == handle) {
          _activeComHandle = null;
        }
      }
      calloc.free(writtenPtr);
      calloc.free(dataPtr);
      calloc.free(timeoutsPtr);
      calloc.free(dcbPtr);
      calloc.free(pathPtr);
    }
  }

  /// Menutup handle COM yang mungkin masih terbuka saat dispose.
  void dispose() {
    if (!PlatformInfo.isWindowsRuntime) return;
    final h = _activeComHandle;
    if (h != null && h != _invalidHandleValue && h != 0) {
      try {
        final kernel32 = ffi.DynamicLibrary.open('kernel32.dll');
        final closeHandle = kernel32
            .lookup<ffi.NativeFunction<_CloseHandleNative>>('CloseHandle')
            .asFunction<_CloseHandleDart>();
        closeHandle(h);
      } catch (_) {}
    }
    _activeComHandle = null;
  }
}
