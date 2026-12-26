import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/printer_models.dart';
import '../services/kassen_printer_service.dart';

final kassenPrinterServiceProvider = Provider<KassenPrinterService>((ref) {
  final service = KassenPrinterService();
  ref.onDispose(service.dispose);
  return service;
});

final printerSettingsProvider =
    StateNotifierProvider<PrinterSettingsNotifier, PrinterSettings>((ref) {
  return PrinterSettingsNotifier(ref.watch(kassenPrinterServiceProvider));
});

class PrinterSettingsNotifier extends StateNotifier<PrinterSettings> {
  PrinterSettingsNotifier(this._service) : super(const PrinterSettings()) {
    _load();
  }

  final KassenPrinterService _service;

  Future<void> _load() async {
    final loaded = await _service.loadSettings();
    if (mounted) state = loaded;
  }

  Future<void> update(PrinterSettings next) async {
    state = next;
    await _service.saveSettings(next);
  }
}

final usbPrintersProvider = FutureProvider<List<UsbPrinterInfo>>((ref) {
  return ref.watch(kassenPrinterServiceProvider).listUsbPrinters();
});

final bluetoothComPortsProvider = FutureProvider<List<ComPortInfo>>((ref) {
  return ref.watch(kassenPrinterServiceProvider).listBluetoothComPorts();
});

final failedPrintRecordsProvider =
    StateNotifierProvider<FailedPrintRecordsNotifier, List<FailedPrintRecord>>(
  (ref) {
    return FailedPrintRecordsNotifier(ref.watch(kassenPrinterServiceProvider));
  },
);

class FailedPrintRecordsNotifier extends StateNotifier<List<FailedPrintRecord>> {
  FailedPrintRecordsNotifier(this._service) : super(const []) {
    reload();
  }

  final KassenPrinterService _service;

  Future<void> reload() async {
    final list = await _service.loadFailedRecords();
    if (mounted) state = list;
  }

  Future<void> remove(String id) async {
    await _service.deleteFailedRecord(id);
    await reload();
  }

  Future<void> clearAll() async {
    await _service.clearFailedRecords();
    if (mounted) state = const [];
  }
}
