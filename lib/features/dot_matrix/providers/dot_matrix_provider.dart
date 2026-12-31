import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../printer/models/printer_models.dart';
import '../models/dot_matrix_models.dart';
import '../services/dot_matrix_printer_service.dart';
import '../services/escp_logo_encoder.dart';

final dotMatrixServiceProvider = Provider<DotMatrixPrinterService>((ref) {
  final svc = DotMatrixPrinterService();
  ref.onDispose(svc.dispose);
  return svc;
});

class DotMatrixSettingsNotifier extends StateNotifier<DotMatrixSettings> {
  DotMatrixSettingsNotifier(this._service) : super(const DotMatrixSettings()) {
    reload();
  }

  final DotMatrixPrinterService _service;

  Future<void> reload() async {
    state = await _service.loadSettings();
  }

  Future<void> save(DotMatrixSettings next, {String actor = 'Admin'}) async {
    await _service.saveSettings(next, actor: actor);
    state = next;
  }
}

final dotMatrixSettingsProvider =
    StateNotifierProvider<DotMatrixSettingsNotifier, DotMatrixSettings>((ref) {
  return DotMatrixSettingsNotifier(ref.watch(dotMatrixServiceProvider));
});

final dotMatrixPrintersProvider =
    FutureProvider.family<List<UsbPrinterInfo>, bool>((ref, onlyEpson) {
  return ref.watch(dotMatrixServiceProvider).listPrinters(onlyEpson: onlyEpson);
});

final dotMatrixComPortsProvider = FutureProvider<List<ComPortInfo>>((ref) {
  return ref.watch(dotMatrixServiceProvider).listComPorts();
});

final dotMatrixHistoryProvider =
    FutureProvider<List<DotMatrixHistoryEntry>>((ref) {
  return ref.watch(dotMatrixServiceProvider).loadHistory();
});

final dotMatrixQueueProvider = FutureProvider<List<DotMatrixPrintJob>>((ref) {
  return ref.watch(dotMatrixServiceProvider).loadQueue();
});

final dotMatrixAuditProvider =
    FutureProvider<List<DotMatrixAuditEntry>>((ref) {
  return ref.watch(dotMatrixServiceProvider).loadAudit();
});

final dotMatrixLogoPreviewProvider =
    FutureProvider<({EncodedEscpLogo? logo, List<String> warnings})>((ref) async {
  final settings = ref.watch(dotMatrixSettingsProvider);
  final warnings = <String>[];
  final logo = await ref
      .watch(dotMatrixServiceProvider)
      .loadEncodedLogo(settings, warningsOut: warnings);
  return (logo: logo, warnings: warnings);
});
