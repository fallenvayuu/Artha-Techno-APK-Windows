import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/liquid_glass_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/glass/glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/printer_models.dart';
import '../models/receipt_data.dart';
import '../providers/printer_provider.dart';

/// Halaman pengaturan & kontrol penuh printer thermal **Kassen DT-369**
/// (Liquid Glass Biru Laut):
/// - Dikelompokkan menjadi 3 tab: **USB**, **Bluetooth**, dan **Struk**.
/// - Tombol **Simpan** dan **Tes Cetak** menempel rapi di bagian bawah.
class PrinterSettingsPage extends ConsumerStatefulWidget {
  const PrinterSettingsPage({super.key});

  @override
  ConsumerState<PrinterSettingsPage> createState() =>
      _PrinterSettingsPageState();
}

class _PrinterSettingsPageState extends ConsumerState<PrinterSettingsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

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
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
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
    final updated =
        _collectCurrentSettings(ref.read(printerSettingsProvider)).copyWith(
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
    final glass = LiquidGlassTheme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;
    final hPad = isWide ? glass.pagePaddingDesktop : glass.pagePaddingMobile;

    final liveWidthMm =
        (double.tryParse(_widthMmCtrl.text.replaceAll(',', '.')) ??
                settings.paperWidthMm)
            .clamp(20.0, PrinterSettings.maxPrintableWidthMm);
    final liveWidthDots = PrinterSettings.mmToDots(liveWidthMm);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('Printer Kassen DT-369', style: glass.titleStyle()),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Pindai Ulang USB & COM Port',
              icon: Icon(Icons.refresh_rounded, color: glass.textPrimary),
              onPressed: _refreshDevices,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!PlatformInfo.isWindows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: glass.readableStatusTextColor(
                              AppTheme.warningColor,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Cetak langsung RAW TSPL aktif di Windows (.exe). Di perangkat ini Anda tetap bisa mengatur template & membuat PDF Nota 80 mm.',
                              style: glass.captionStyle(
                                color: glass.textPrimary,
                              ),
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
                    final statusColor = pending > 0
                        ? glass.primaryAccent
                        : (_lastStatusSuccess
                            ? AppTheme.successColor
                            : glass.danger);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        padding: const EdgeInsets.all(12),
                        overrideColor: statusColor.withValues(
                          alpha: glass.isDark ? 0.24 : 0.10,
                        ),
                        borderColor: statusColor.withValues(alpha: 0.35),
                        showShadow: false,
                        child: Row(
                          children: [
                            if (pending > 0)
                              const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              Icon(
                                _lastStatusSuccess
                                    ? Icons.check_circle_rounded
                                    : Icons.error_outline_rounded,
                                color:
                                    glass.readableStatusTextColor(statusColor),
                              ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                pending > 0
                                    ? 'Antrean cetak berjalan ($pending job menunggu)...'
                                    : (_lastStatusMessage ?? ''),
                                style: glass.captionStyle(
                                  color: glass.textPrimary,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                // 3 Tab sesuai PRD: USB, Bluetooth, Struk
                GlassCard(
                  padding: const EdgeInsets.all(4),
                  radius: 16,
                  showShadow: false,
                  child: TabBar(
                    controller: _tabController,
                    dividerColor: Colors.transparent,
                    indicatorSize: TabBarIndicatorSize.tab,
                    labelColor: Colors.white,
                    unselectedLabelColor: glass.textSecondary,
                    labelStyle: glass.bodyStyle(weight: FontWeight.w700),
                    indicator: BoxDecoration(
                      gradient: glass.primaryGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    tabs: [
                      const Tab(
                        icon: Icon(Icons.usb_rounded, size: 17),
                        text: 'USB',
                        height: 44,
                        iconMargin: EdgeInsets.only(bottom: 2),
                      ),
                      const Tab(
                        icon: Icon(Icons.bluetooth_rounded, size: 17),
                        text: 'Bluetooth',
                        height: 44,
                        iconMargin: EdgeInsets.only(bottom: 2),
                      ),
                      Tab(
                        icon: const Icon(Icons.receipt_long_rounded, size: 17),
                        text: failedList.isEmpty
                            ? 'Struk'
                            : 'Struk (${failedList.length})',
                        height: 44,
                        iconMargin: const EdgeInsets.only(bottom: 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // TAB 1: USB & Mode Koneksi
                ListView(
                  padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
                  children: [
                    GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Mode Koneksi', style: glass.subtitleStyle()),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: PrintMode.values.map((m) {
                              return GlassStatusChip(
                                label: m.label,
                                selected: settings.printMode == m,
                                onTap: () {
                                  ref
                                      .read(printerSettingsProvider.notifier)
                                      .update(settings.copyWith(printMode: m));
                                },
                              );
                            }).toList(),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Divider(
                              height: 1,
                              color: glass.subtleDividerColor,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(Icons.usb_rounded,
                                  size: 19, color: glass.sheenEnd),
                              const SizedBox(width: 6),
                              Text(
                                'Jalur USB (Windows Print Spooler)',
                                style: glass.bodyStyle(weight: FontWeight.w700),
                              ),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: _refreshDevices,
                                icon:
                                    const Icon(Icons.refresh_rounded, size: 16),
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
                                  style: glass.captionStyle(),
                                );
                              }
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: printers.map((p) {
                                  final selected = _usbNameCtrl.text
                                          .trim()
                                          .toLowerCase() ==
                                      p.name.toLowerCase();
                                  return GlassStatusChip.status(
                                    label:
                                        '${p.name} (${p.portName} • ${p.statusLabel})',
                                    color: p.isReady
                                        ? AppTheme.successColor
                                        : glass.danger,
                                    selected: selected,
                                    icon: p.isReady
                                        ? Icons.print_rounded
                                        : Icons.print_disabled_rounded,
                                    onTap: () {
                                      setState(
                                        () => _usbNameCtrl.text = p.name,
                                      );
                                    },
                                  );
                                }).toList(),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          GlassInput(
                            controller: _usbNameCtrl,
                            labelText: 'Nama Printer USB Utama',
                            hintText: 'Kassen DT-369',
                            prefixIcon: Icons.print_outlined,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Prefix matching otomatis cocok bila berubah jadi "Kassen DT-369 (Copy 1)"',
                            style: glass.captionStyle(),
                          ),
                          const SizedBox(height: 6),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Auto-match awalan nama driver (Kassen DT-369*)',
                              style: glass.bodyStyle(weight: FontWeight.w500),
                            ),
                            value: settings.usbPrefixMatch,
                            onChanged: (v) {
                              ref
                                  .read(printerSettingsProvider.notifier)
                                  .update(settings.copyWith(usbPrefixMatch: v));
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // TAB 2: Bluetooth Virtual COM
                ListView(
                  padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
                  children: [
                    GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.bluetooth_rounded,
                                  size: 19, color: glass.sheenEnd),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Jalur Bluetooth (Outgoing Virtual COM)',
                                  style:
                                      glass.bodyStyle(weight: FontWeight.w700),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _refreshDevices,
                                icon:
                                    const Icon(Icons.refresh_rounded, size: 16),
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
                                  style: glass.captionStyle(),
                                );
                              }
                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: ports.map((c) {
                                  final selected = _comPortCtrl.text
                                          .trim()
                                          .toUpperCase() ==
                                      c.portName;
                                  return GlassStatusChip(
                                    label: c.displayLabel,
                                    selected: selected,
                                    icon: c.isLikelyBluetooth
                                        ? Icons.bluetooth_connected_rounded
                                        : Icons.cable_rounded,
                                    onTap: () {
                                      setState(
                                        () => _comPortCtrl.text = c.portName,
                                      );
                                    },
                                  );
                                }).toList(),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 2,
                                child: GlassInput(
                                  controller: _comPortCtrl,
                                  labelText: 'Port COM Bluetooth',
                                  hintText: 'Contoh: COM4',
                                  prefixIcon: Icons.settings_input_component_rounded,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Baud Rate',
                                      style: glass.captionStyle(
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<int>(
                                      key: ValueKey(
                                        'baud_${settings.bluetoothBaudRate}',
                                      ),
                                      initialValue: settings.bluetoothBaudRate,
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
                                              .read(printerSettingsProvider
                                                  .notifier)
                                              .update(
                                                settings.copyWith(
                                                  bluetoothBaudRate: v,
                                                ),
                                              );
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // TAB 3: Struk, Media, Kalibrasi, PDF 80 mm & Reprint
                ListView(
                  padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
                  children: [
                    GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Profil Media & Kalibrasi Sensor (203 DPI)',
                            style: glass.subtitleStyle(),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: MediaSensorMode.values.map((mode) {
                              return GlassStatusChip(
                                label: '${mode.label} (${mode.tsplGapLabel})',
                                selected: settings.sensorMode == mode,
                                onTap: () => _onSensorModeChanged(mode),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: GlassInput(
                                  controller: _widthMmCtrl,
                                  labelText: 'Lebar (mm) • $liveWidthDots dots',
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
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: GlassInput(
                                  controller: _heightMmCtrl,
                                  labelText: 'Tinggi Label (mm)',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: GlassInput(
                                  controller: _gapMmCtrl,
                                  enabled: settings.sensorMode ==
                                      MediaSensorMode.gapLabel,
                                  labelText: 'Gap Stiker (mm)',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Kirim kalibrasi otomatis saat ganti profil media',
                              style: glass.bodyStyle(weight: FontWeight.w500),
                            ),
                            value: settings.autoCalibrateOnMediaChange,
                            onChanged: (v) {
                              ref
                                  .read(printerSettingsProvider.notifier)
                                  .update(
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
                              GlassButton(
                                label: 'Kalibrasi GAPDETECT',
                                variant: GlassButtonVariant.secondary,
                                icon: Icons.straighten_rounded,
                                height: 40,
                                onPressed: _busy
                                    ? null
                                    : () => _runCalibration(
                                          useAutoDetect: false,
                                        ),
                              ),
                              GlassButton(
                                label: 'Kalibrasi AUTODETECT',
                                variant: GlassButtonVariant.secondary,
                                icon: Icons.tune_rounded,
                                height: 40,
                                onPressed: _busy
                                    ? null
                                    : () => _runCalibration(
                                          useAutoDetect: true,
                                        ),
                              ),
                              GlassButton(
                                label: 'Preview PDF 80 mm',
                                variant: GlassButtonVariant.secondary,
                                icon: Icons.picture_as_pdf_outlined,
                                height: 40,
                                onPressed: _busy ? null : _exportSamplePdf,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Header Toko & Template Nota',
                            style: glass.subtitleStyle(),
                          ),
                          const SizedBox(height: 12),
                          GlassInput(
                            controller: _storeNameCtrl,
                            labelText: 'Nama Toko',
                          ),
                          const SizedBox(height: 10),
                          GlassInput(
                            controller: _storeAddressCtrl,
                            labelText: 'Alamat Lengkap Toko',
                          ),
                          const SizedBox(height: 10),
                          GlassInput(
                            controller: _storePhoneCtrl,
                            labelText: 'Telp / WhatsApp Toko',
                          ),
                          const SizedBox(height: 10),
                          GlassInput(
                            controller: _footerNoteCtrl,
                            labelText: 'Pesan Footer Nota',
                            maxLines: 3,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Riwayat Gagal Cetak (${failedList.length}) — Reprint',
                          style: glass.subtitleStyle(),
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
                    const SizedBox(height: 8),
                    if (failedList.isEmpty)
                      GlassCard(
                        child: Text(
                          'Tidak ada transaksi gagal cetak. Semua cetakan berhasil atau belum ada antrean gagal.',
                          style: glass.captionStyle(),
                        ),
                      )
                    else
                      GlassCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < failedList.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  color: glass.subtleDividerColor,
                                ),
                              ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      glass.danger.withValues(alpha: 0.14),
                                  child: Icon(
                                    Icons.print_disabled_rounded,
                                    color: glass.readableStatusTextColor(
                                      glass.danger,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  '${failedList[i].receipt.invoiceNumber} • ${failedList[i].receipt.customerName}',
                                  style: glass.bodyStyle(
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  '${AppFormatters.dateTime(failedList[i].failedAt)} • Percobaan: ${failedList[i].retryCount + 1}\n'
                                  '${failedList[i].errorMessage}',
                                  style: glass.captionStyle(),
                                ),
                                isThreeLine: true,
                                trailing: Wrap(
                                  spacing: 4,
                                  children: [
                                    IconButton(
                                      tooltip: 'Cetak Ulang (Reprint)',
                                      icon: Icon(
                                        Icons.refresh_rounded,
                                        color: glass.primaryAccent,
                                      ),
                                      onPressed: _busy
                                          ? null
                                          : () => _reprintRecord(failedList[i]),
                                    ),
                                    IconButton(
                                      tooltip: 'Simpan PDF 80 mm',
                                      icon: const Icon(
                                        Icons.picture_as_pdf_outlined,
                                      ),
                                      onPressed: _busy
                                          ? null
                                          : () async {
                                              final path = await ref
                                                  .read(
                                                    kassenPrinterServiceProvider,
                                                  )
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
                                        color: glass.danger,
                                      ),
                                      onPressed: () => ref
                                          .read(
                                            failedPrintRecordsProvider.notifier,
                                          )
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
              ],
            ),
          ),

          // Tombol Simpan & Tes Cetak menempel di bawah sesuai PRD
          Container(
            padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 16),
            decoration: BoxDecoration(
              color: glass.fillFor(LiquidGlassTier.dense),
              border: Border(
                top: BorderSide(color: glass.glassBorderColor, width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GlassButton(
                    label: 'Simpan',
                    icon: Icons.save_rounded,
                    isLoading: _busy,
                    expand: true,
                    onPressed: _busy ? null : () => _saveSettings(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlassButton(
                    label: 'Tes Cetak',
                    variant: GlassButtonVariant.secondary,
                    icon: Icons.print_rounded,
                    expand: true,
                    onPressed: _busy ? null : _runTestPrint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
