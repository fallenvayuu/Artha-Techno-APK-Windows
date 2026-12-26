import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/printer_models.dart';
import '../models/receipt_data.dart';
import '../providers/printer_provider.dart';

/// Halaman pengaturan & kontrol penuh printer thermal **Kassen DT-369**
/// (USB Print Spooler, Bluetooth Virtual COM, Profil Media, Kalibrasi, Tes Cetak,
/// Generator PDF 80 mm, dan Riwayat Gagal Cetak / Reprint).
class PrinterSettingsPage extends ConsumerStatefulWidget {
  const PrinterSettingsPage({super.key});

  @override
  ConsumerState<PrinterSettingsPage> createState() =>
      _PrinterSettingsPageState();
}

class _PrinterSettingsPageState extends ConsumerState<PrinterSettingsPage> {
  final _usbNameCtrl = TextEditingController();
  final _comPortCtrl = TextEditingController();
  final _widthMmCtrl = TextEditingController();
  final _heightMmCtrl = TextEditingController();
  final _gapMmCtrl = TextEditingController();
  final _storeNameCtrl = TextEditingController();
  final _storeAddressCtrl = TextEditingController();
  final _storePhoneCtrl = TextEditingController();
  final _footerNoteCtrl = TextEditingController();

  bool _hydrated = false;
  bool _busy = false;
  String? _lastStatusMessage;
  bool _lastStatusSuccess = true;

  @override
  void dispose() {
    _usbNameCtrl.dispose();
    _comPortCtrl.dispose();
    _widthMmCtrl.dispose();
    _heightMmCtrl.dispose();
    _gapMmCtrl.dispose();
    _storeNameCtrl.dispose();
    _storeAddressCtrl.dispose();
    _storePhoneCtrl.dispose();
    _footerNoteCtrl.dispose();
    super.dispose();
  }

  void _syncControllersFrom(PrinterSettings s) {
    if (_hydrated) return;
    _hydrated = true;
    _usbNameCtrl.text = s.preferredUsbPrinter;
    _comPortCtrl.text = s.bluetoothComPort;
    _widthMmCtrl.text = _fmt(s.paperWidthMm);
    _heightMmCtrl.text = _fmt(s.paperHeightMm);
    _gapMmCtrl.text = _fmt(s.gapMm);
    _storeNameCtrl.text = s.storeName;
    _storeAddressCtrl.text = s.storeAddress;
    _storePhoneCtrl.text = s.storePhone;
    _footerNoteCtrl.text = s.footerNote;
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  PrinterSettings _collectCurrentSettings(PrinterSettings base) {
    final width = (double.tryParse(_widthMmCtrl.text.replaceAll(',', '.')) ??
            base.paperWidthMm)
        .clamp(20.0, PrinterSettings.maxPrintableWidthMm);
    final height = (double.tryParse(_heightMmCtrl.text.replaceAll(',', '.')) ??
            base.paperHeightMm)
        .clamp(15.0, 400.0);
    final gap = (double.tryParse(_gapMmCtrl.text.replaceAll(',', '.')) ??
            base.gapMm)
        .clamp(0.0, 10.0);

    return base.copyWith(
      preferredUsbPrinter: _usbNameCtrl.text.trim(),
      bluetoothComPort: _comPortCtrl.text.trim().toUpperCase(),
      paperWidthMm: width,
      paperHeightMm: height,
      gapMm: gap,
      storeName: _storeNameCtrl.text.trim().isEmpty
          ? 'CV ARTHA TECHNO'
          : _storeNameCtrl.text.trim(),
      storeAddress: _storeAddressCtrl.text.trim(),
      storePhone: _storePhoneCtrl.text.trim(),
      footerNote: _footerNoteCtrl.text.trim(),
    );
  }

  Future<void> _saveSettings({bool showToast = true}) async {
    final current = ref.read(printerSettingsProvider);
    final updated = _collectCurrentSettings(current);
    await ref.read(printerSettingsProvider.notifier).update(updated);
    if (mounted && showToast) {
      showAppSnackBar(context, 'Pengaturan printer Kassen DT-369 disimpan.');
    }
  }

  void _refreshDevices() {
    ref.invalidate(usbPrintersProvider);
    ref.invalidate(bluetoothComPortsProvider);
  }

  Future<void> _runTestPrint() async {
    await _saveSettings(showToast: false);
    final settings = ref.read(printerSettingsProvider);
    setState(() => _busy = true);
    try {
      final res = await ref
          .read(kassenPrinterServiceProvider)
          .printTestPage(settingsOverride: settings);
      if (!mounted) return;
      setState(() {
        _lastStatusMessage =
            '${res.message} (${res.durationMs} ms${res.usedFallback ? ' • Auto-Fallback' : ''})';
        _lastStatusSuccess = res.success;
      });
      showAppSnackBar(context, _lastStatusMessage!, isError: !res.success);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runCalibration({required bool useAutoDetect}) async {
    await _saveSettings(showToast: false);
    final settings = ref.read(printerSettingsProvider);
    setState(() => _busy = true);
    try {
      final res = await ref.read(kassenPrinterServiceProvider).calibratePaper(
            useAutoDetect: useAutoDetect,
            settingsOverride: settings,
          );
      if (!mounted) return;
      final cmd = useAutoDetect ? 'AUTODETECT' : 'GAPDETECT';
      setState(() {
        _lastStatusMessage = res.success
            ? 'Perintah kalibrasi $cmd terkirim via ${res.channelUsed} (${res.durationMs} ms).'
            : 'Kalibrasi $cmd gagal: ${res.message}';
        _lastStatusSuccess = res.success;
      });
      showAppSnackBar(context, _lastStatusMessage!, isError: !res.success);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportSamplePdf() async {
    await _saveSettings(showToast: false);
    final settings = ref.read(printerSettingsProvider);
    final user = ref.read(currentUserProvider);
    final sample = ReceiptData.sample(
      settings: settings,
      cashierName: user?.name ?? 'Kasir',
    );
    setState(() => _busy = true);
    try {
      final path = await ref
          .read(kassenPrinterServiceProvider)
          .saveOrShareReceiptPdf(sample);
      if (mounted && PlatformInfo.isWindows && path != null) {
        showAppSnackBar(context, 'PDF nota 80 mm tersimpan di: $path');
      }
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, 'Gagal membuat PDF: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onSensorModeChanged(MediaSensorMode next) async {
    final prev = ref.read(printerSettingsProvider).sensorMode;
    final updated = _collectCurrentSettings(ref.read(printerSettingsProvider))
        .copyWith(
      sensorMode: next,
      gapMm: next.defaultGapMm,
      gapOffsetMm: next.defaultOffsetMm,
    );
    _gapMmCtrl.text = _fmt(next.defaultGapMm);
    await ref.read(printerSettingsProvider.notifier).update(updated);

    if (prev != next && mounted) {
      if (updated.autoCalibrateOnMediaChange && PlatformInfo.isWindows) {
        await _runCalibration(useAutoDetect: false);
      } else {
        showAppSnackBar(
          context,
          'Profil media berubah ke ${next.label}. Disarankan klik "Kalibrasi GAPDETECT" agar hasil cetak tidak meleset.',
        );
      }
    }
  }

  Future<void> _reprintRecord(FailedPrintRecord record) async {
    setState(() => _busy = true);
    try {
      final res = await ref
          .read(kassenPrinterServiceProvider)
          .reprintFailed(record.id);
      await ref.read(failedPrintRecordsProvider.notifier).reload();
      if (!mounted) return;
      showAppSnackBar(
        context,
        res.success
            ? 'Cetak ulang ${record.receipt.invoiceNumber} berhasil (${res.channelUsed})!'
            : 'Cetak ulang gagal: ${res.message}',
        isError: !res.success,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(printerSettingsProvider);
    _syncControllersFrom(settings);

    final usbAsync = ref.watch(usbPrintersProvider);
    final comAsync = ref.watch(bluetoothComPortsProvider);
    final failedList = ref.watch(failedPrintRecordsProvider);
    final service = ref.watch(kassenPrinterServiceProvider);
    final cs = Theme.of(context).colorScheme;
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;

    final liveWidthMm =
        (double.tryParse(_widthMmCtrl.text.replaceAll(',', '.')) ??
                settings.paperWidthMm)
            .clamp(20.0, PrinterSettings.maxPrintableWidthMm);
    final liveWidthDots = PrinterSettings.mmToDots(liveWidthMm);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Printer Kassen DT-369'),
        actions: [
          IconButton(
            tooltip: 'Pindai Ulang USB & COM Port',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refreshDevices,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 38)),
              onPressed: _busy ? null : () => _saveSettings(),
              icon: const Icon(Icons.save_rounded, size: 18),
              label: const Text('Simpan'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isWide ? 980 : double.infinity),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              isWide ? 24 : 16,
              12,
              isWide ? 24 : 16,
              64,
            ),
            children: [
              if (!PlatformInfo.isWindows)
                Card(
                  color: Colors.amber.withValues(alpha: 0.14),
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded,
                            color: AppTheme.warningColor),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Cetak langsung RAW TSPL (USB Spooler & Bluetooth COM) aktif di versi Windows (.exe). '
                            'Di perangkat ini Anda tetap bisa mengatur template & membuat PDF Nota 80 mm.',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Status antrean cetak & hasil operasi terakhir
              ValueListenableBuilder<int>(
                valueListenable: service.pendingJobsCount,
                builder: (_, pending, __) {
                  if (pending == 0 && _lastStatusMessage == null) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      color: (pending > 0
                              ? cs.primary
                              : (_lastStatusSuccess
                                  ? AppTheme.successColor
                                  : AppTheme.dangerColor))
                          .withValues(alpha: 0.1),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            if (pending > 0)
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            else
                              Icon(
                                _lastStatusSuccess
                                    ? Icons.check_circle_rounded
                                    : Icons.error_outline_rounded,
                                color: _lastStatusSuccess
                                    ? AppTheme.successColor
                                    : AppTheme.dangerColor,
                              ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                pending > 0
                                    ? 'Antrean cetak berjalan ($pending job menunggu)...'
                                    : (_lastStatusMessage ?? ''),
                                style: const TextStyle(
                                  fontSize: 12.8,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),

              // 1. Koneksi Ganda
              const _SectionLabel(title: '1. Koneksi Ganda (USB & Bluetooth)'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mode Koneksi',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: PrintMode.values.map((m) {
                          return ChoiceChip(
                            label: Text(m.label),
                            selected: settings.printMode == m,
                            onSelected: (_) {
                              ref
                                  .read(printerSettingsProvider.notifier)
                                  .update(settings.copyWith(printMode: m));
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // USB Section
                      Row(
                        children: [
                          const Icon(Icons.usb_rounded, size: 19),
                          const SizedBox(width: 6),
                          const Text(
                            'Jalur USB (Windows Print Spooler / RAW)',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: _refreshDevices,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Scan USB'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      usbAsync.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('Gagal scan USB: $e'),
                        data: (printers) {
                          if (printers.isEmpty) {
                            return Text(
                              PlatformInfo.isWindows
                                  ? 'Tidak ada printer Windows terdeteksi. Pastikan driver Kassen DT-369 terpasang.'
                                  : 'Scan USB aktif di Windows.',
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurfaceVariant,
                              ),
                            );
                          }
                          return Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: printers.map((p) {
                              final selected = _usbNameCtrl.text
                                      .trim()
                                      .toLowerCase() ==
                                  p.name.toLowerCase();
                              return ActionChip(
                                avatar: Icon(
                                  p.isReady
                                      ? Icons.print_rounded
                                      : Icons.print_disabled_rounded,
                                  size: 16,
                                  color: p.isReady
                                      ? AppTheme.successColor
                                      : AppTheme.dangerColor,
                                ),
                                label: Text(
                                  '${p.name} (${p.portName} • ${p.statusLabel})',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                  ),
                                ),
                                onPressed: () {
                                  setState(() => _usbNameCtrl.text = p.name);
                                },
                              );
                            }).toList(),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _usbNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Printer USB Utama',
                          hintText: 'Kassen DT-369',
                          helperText:
                              'Prefix matching otomatis cocok bila berubah jadi "Kassen DT-369 (Copy 1)"',
                        ),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Auto-match awalan nama driver (Kassen DT-369*)',
                        ),
                        value: settings.usbPrefixMatch,
                        onChanged: (v) {
                          ref
                              .read(printerSettingsProvider.notifier)
                              .update(settings.copyWith(usbPrefixMatch: v));
                        },
                      ),

                      const Divider(height: 24),

                      // Bluetooth COM Section
                      Row(
                        children: [
                          const Icon(Icons.bluetooth_rounded, size: 19),
                          const SizedBox(width: 6),
                          const Text(
                            'Jalur Bluetooth (Outgoing Virtual COM Port)',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: _refreshDevices,
                            icon: const Icon(Icons.refresh_rounded, size: 16),
                            label: const Text('Scan COM'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      comAsync.when(
                        loading: () => const LinearProgressIndicator(),
                        error: (e, _) => Text('Gagal scan COM: $e'),
                        data: (ports) {
                          if (ports.isEmpty) {
                            return Text(
                              PlatformInfo.isWindows
                                  ? 'Belum ada port COM aktif. Lakukan pairing Bluetooth Kassen DT-369 di Windows Settings (PIN 0000/1234).'
                                  : 'Scan COM aktif di Windows.',
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurfaceVariant,
                              ),
                            );
                          }
                          return Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: ports.map((c) {
                              final selected = _comPortCtrl.text
                                      .trim()
                                      .toUpperCase() ==
                                  c.portName;
                              return ActionChip(
                                avatar: Icon(
                                  c.isLikelyBluetooth
                                      ? Icons.bluetooth_connected_rounded
                                      : Icons.cable_rounded,
                                  size: 16,
                                  color: c.isLikelyBluetooth
                                      ? cs.primary
                                      : cs.onSurfaceVariant,
                                ),
                                label: Text(
                                  c.displayLabel,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                  ),
                                ),
                                onPressed: () {
                                  setState(
                                      () => _comPortCtrl.text = c.portName);
                                },
                              );
                            }).toList(),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextField(
                              controller: _comPortCtrl,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(
                                labelText: 'Port COM Bluetooth',
                                hintText: 'Contoh: COM4',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              key: ValueKey('baud_${settings.bluetoothBaudRate}'),
                              initialValue: settings.bluetoothBaudRate,
                              decoration:
                                  const InputDecoration(labelText: 'Baud Rate'),
                              items: const [9600, 19200, 38400, 115200]
                                  .map(
                                    (b) => DropdownMenuItem(
                                      value: b,
                                      child: Text('$b'),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  ref
                                      .read(printerSettingsProvider.notifier)
                                      .update(settings.copyWith(
                                          bluetoothBaudRate: v));
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 2. Media & Kalibrasi
              const _SectionLabel(
                  title: '2. Profil Media & Kalibrasi Sensor (203 DPI)'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Jenis Sensor Media',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: MediaSensorMode.values.map((mode) {
                          return ChoiceChip(
                            label: Text(
                              '${mode.label} (${mode.tsplGapLabel})',
                            ),
                            selected: settings.sensorMode == mode,
                            onSelected: (_) => _onSensorModeChanged(mode),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _widthMmCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.,]'),
                                ),
                              ],
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                labelText: 'Lebar Area Cetak (mm)',
                                helperText:
                                    'Maks 78 mm • $liveWidthDots dots (8 dots/mm)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _heightMmCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Tinggi Label (mm)',
                                helperText:
                                    'Otomatis dinamis pada mode Continuous',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _gapMmCtrl,
                              enabled:
                                  settings.sensorMode == MediaSensorMode.gapLabel,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: const InputDecoration(
                                labelText: 'Gap Stiker (mm)',
                                helperText: 'Default 2 mm (Gap/Label)',
                              ),
                            ),
                          ),
                        ],
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Kirim kalibrasi otomatis saat ganti profil media',
                        ),
                        value: settings.autoCalibrateOnMediaChange,
                        onChanged: (v) {
                          ref.read(printerSettingsProvider.notifier).update(
                                settings.copyWith(
                                  autoCalibrateOnMediaChange: v,
                                ),
                              );
                        },
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: _busy
                                ? null
                                : () => _runCalibration(useAutoDetect: false),
                            icon: const Icon(Icons.straighten_rounded, size: 18),
                            label: const Text('Kalibrasi (GAPDETECT)'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => _runCalibration(useAutoDetect: true),
                            icon: const Icon(Icons.tune_rounded, size: 18),
                            label: const Text('Kalibrasi (AUTODETECT)'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 3. Identitas Toko & Nota
              const _SectionLabel(title: '3. Header Toko & Template Nota'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                        controller: _storeNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Toko',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _storeAddressCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Alamat Lengkap Toko',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _storePhoneCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Telp / WhatsApp Toko',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _footerNoteCtrl,
                        minLines: 2,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Pesan Footer Nota',
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 4. Tes Cetak & PDF 80 mm
              const _SectionLabel(
                  title: '4. Tes Cetak Silent & Bukti Nota PDF 80 mm'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy ? null : _runTestPrint,
                        icon: const Icon(Icons.print_rounded),
                        label: const Text('Tes Cetak (RAW TSPL)'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _exportSamplePdf,
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('Simpan / Preview PDF 80 mm'),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 5. Riwayat Gagal Cetak (Reprint)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SectionLabel(
                    title:
                        '5. Riwayat Gagal Cetak (${failedList.length}) — Reprint',
                  ),
                  if (failedList.isNotEmpty)
                    TextButton(
                      onPressed: () async {
                        final ok = await showConfirmDialog(
                          context,
                          title: 'Hapus Semua Riwayat?',
                          message:
                              'Semua data gagal cetak akan dihapus dari daftar.',
                          confirmLabel: 'Hapus Semua',
                          destructive: true,
                        );
                        if (ok) {
                          await ref
                              .read(failedPrintRecordsProvider.notifier)
                              .clearAll();
                        }
                      },
                      child: const Text('Hapus Semua'),
                    ),
                ],
              ),
              if (failedList.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'Tidak ada transaksi gagal cetak. Semua cetakan berhasil atau belum ada antrean gagal.',
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < failedList.length; i++) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFFEE2E2),
                            child: Icon(
                              Icons.print_disabled_rounded,
                              color: AppTheme.dangerColor,
                            ),
                          ),
                          title: Text(
                            '${failedList[i].receipt.invoiceNumber} • ${failedList[i].receipt.customerName}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${AppFormatters.dateTime(failedList[i].failedAt)} • Percobaan: ${failedList[i].retryCount + 1}\n'
                            '${failedList[i].errorMessage}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          isThreeLine: true,
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                tooltip: 'Cetak Ulang (Reprint)',
                                icon: Icon(
                                  Icons.refresh_rounded,
                                  color: cs.primary,
                                ),
                                onPressed: _busy
                                    ? null
                                    : () => _reprintRecord(failedList[i]),
                              ),
                              IconButton(
                                tooltip: 'Simpan PDF 80 mm',
                                icon: const Icon(
                                    Icons.picture_as_pdf_outlined),
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        final path = await ref
                                            .read(kassenPrinterServiceProvider)
                                            .saveOrShareReceiptPdf(
                                              failedList[i].receipt,
                                            );
                                        if (mounted &&
                                            PlatformInfo.isWindows &&
                                            path != null) {
                                          showAppSnackBar(
                                            context,
                                            'PDF tersimpan di: $path',
                                          );
                                        }
                                      },
                              ),
                              IconButton(
                                tooltip: 'Hapus',
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  color: cs.error,
                                ),
                                onPressed: () => ref
                                    .read(failedPrintRecordsProvider.notifier)
                                    .remove(failedList[i].id),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
      ),
    );
  }
}
