import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/liquid_glass_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/glass/glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/dot_matrix_models.dart';
import '../models/nota_print_model.dart';
import '../providers/dot_matrix_provider.dart';
import '../services/escp_logo_encoder.dart';
import '../services/nota_privacy_guard.dart';
import 'widgets/dot_matrix_preview_dialog.dart';

/// Halaman pengaturan **Printer Nota Epson LX-300+II (Dot Matrix ESC/P)**
/// dengan 4 tab sesuai Liquid Glass Biru Laut & wireframe §15:
/// **Koneksi**, **Kertas**, **Logo**, **Template & Riwayat**.
class DotMatrixSettingsPage extends ConsumerStatefulWidget {
  const DotMatrixSettingsPage({super.key});

  @override
  ConsumerState<DotMatrixSettingsPage> createState() =>
      _DotMatrixSettingsPageState();
}

class _DotMatrixSettingsPageState extends ConsumerState<DotMatrixSettingsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  final _printerCtrl = TextEditingController();
  final _lptCtrl = TextEditingController();
  final _comCtrl = TextEditingController();
  final _uncCtrl = TextEditingController();
  final _backupCtrl = TextEditingController();
  final _customWCtrl = TextEditingController();
  final _customHCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _npwpCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _footerCtrl = TextEditingController();
  final _warrantyCtrl = TextEditingController();

  bool _hydrated = false;
  bool _onlyEpson = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _printerCtrl.dispose();
    _lptCtrl.dispose();
    _comCtrl.dispose();
    _uncCtrl.dispose();
    _backupCtrl.dispose();
    _customWCtrl.dispose();
    _customHCtrl.dispose();
    _companyCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _npwpCtrl.dispose();
    _locationCtrl.dispose();
    _footerCtrl.dispose();
    _warrantyCtrl.dispose();
    super.dispose();
  }

  void _hydrate(DotMatrixSettings s) {
    if (_hydrated) return;
    _hydrated = true;
    _printerCtrl.text = s.preferredPrinterName;
    _lptCtrl.text = s.lptPort;
    _comCtrl.text = s.serialPort;
    _uncCtrl.text = s.uncSharePath;
    _backupCtrl.text = s.backupPrinterName;
    _customWCtrl.text = s.customWidthInches.toStringAsFixed(1);
    _customHCtrl.text = s.customHeightInches.toStringAsFixed(1);
    _companyCtrl.text = s.companyName;
    _addressCtrl.text = s.companyAddress;
    _phoneCtrl.text = s.companyPhone;
    _npwpCtrl.text = s.companyNpwp;
    _locationCtrl.text = s.branchLocation;
    _footerCtrl.text = s.footerNote;
    _warrantyCtrl.text = s.warrantyNote;
  }

  DotMatrixSettings _collect(DotMatrixSettings base) {
    final wIn = double.tryParse(_customWCtrl.text.replaceAll(',', '.')) ??
        base.customWidthInches;
    final hIn = double.tryParse(_customHCtrl.text.replaceAll(',', '.')) ??
        base.customHeightInches;

    return base.copyWith(
      preferredPrinterName: _printerCtrl.text.trim().isEmpty
          ? 'EPSON LX-300+II ESC/P'
          : _printerCtrl.text.trim(),
      lptPort: _lptCtrl.text.trim().isEmpty ? 'LPT1' : _lptCtrl.text.trim(),
      serialPort: _comCtrl.text.trim().toUpperCase(),
      uncSharePath: _uncCtrl.text.trim(),
      backupPrinterName: _backupCtrl.text.trim(),
      customWidthInches: wIn.clamp(4.0, 10.0),
      customHeightInches: hIn.clamp(2.0, 14.0),
      companyName: _companyCtrl.text.trim().isEmpty
          ? 'ARTHA TECHNO, CV'
          : _companyCtrl.text.trim(),
      companyAddress: _addressCtrl.text.trim(),
      companyPhone: _phoneCtrl.text.trim(),
      companyNpwp: _npwpCtrl.text.trim(),
      branchLocation: _locationCtrl.text.trim().isEmpty
          ? 'UTAMA'
          : _locationCtrl.text.trim(),
      footerNote: _footerCtrl.text.trim(),
      warrantyNote: _warrantyCtrl.text.trim(),
    );
  }

  Future<bool> _save({bool showToast = true}) async {
    final isAdmin = ref.read(isAdminProvider);
    if (!isAdmin) {
      if (showToast && mounted) {
        showAppSnackBar(
          context,
          'Hanya Admin yang dapat mengubah pengaturan printer & template.',
          isError: true,
        );
      }
      return false;
    }

    final base = ref.read(dotMatrixSettingsProvider);
    final next = _collect(base);
    final actor = ref.read(currentUserProvider)?.name ?? 'Admin';
    try {
      await ref
          .read(dotMatrixSettingsProvider.notifier)
          .save(next, actor: actor);
      ref.invalidate(dotMatrixAuditProvider);
      if (showToast && mounted) {
        showAppSnackBar(
          context,
          'Pengaturan Epson LX-300+II disimpan.',
        );
      }
      return true;
    } on NotaPrivacyViolationException catch (e) {
      if (mounted) {
        showAppSnackBar(context, e.message, isError: true);
      }
      return false;
    }
  }

  Future<void> _pickLogoFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg', 'bmp', 'gif'],
    );
    final path = res?.files.single.path;
    if (path == null || path.isEmpty) return;

    final base = ref.read(dotMatrixSettingsProvider);
    final next = _collect(base).copyWith(customLogoPath: path);
    final actor = ref.read(currentUserProvider)?.name ?? 'Admin';
    EscpLogoEncoder.clearCache();
    await ref.read(dotMatrixSettingsProvider.notifier).save(next, actor: actor);
    ref.invalidate(dotMatrixLogoPreviewProvider);
    if (mounted) {
      showAppSnackBar(context, 'Logo baru dimuat & cache diperbarui.');
    }
  }

  Future<void> _testPrint() async {
    final isAdmin = ref.read(isAdminProvider);
    if (isAdmin) await _save(showToast: false);
    final actor = ref.read(currentUserProvider)?.name ?? 'Kasir';
    final settings = _collect(ref.read(dotMatrixSettingsProvider));
    setState(() => _busy = true);
    try {
      final res = await ref
          .read(dotMatrixServiceProvider)
          .printTestPage(actor: actor, settingsOverride: settings);
      ref.invalidate(dotMatrixHistoryProvider);
      if (mounted) {
        showAppSnackBar(context, res.message, isError: !res.success);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _testLogoPrint() async {
    final actor = ref.read(currentUserProvider)?.name ?? 'Admin';
    final settings = _collect(ref.read(dotMatrixSettingsProvider));
    setState(() => _busy = true);
    try {
      final res = await ref
          .read(dotMatrixServiceProvider)
          .printLogoTest(actor: actor, settingsOverride: settings);
      ref.invalidate(dotMatrixHistoryProvider);
      if (mounted) {
        showAppSnackBar(context, res.message, isError: !res.success);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(dotMatrixSettingsProvider);
    _hydrate(settings);
    final isAdmin = ref.watch(isAdminProvider);
    final glass = LiquidGlassTheme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;
    final hPad = isWide ? glass.pagePaddingDesktop : glass.pagePaddingMobile;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text('Printer Nota (Epson LX-300+II)', style: glass.titleStyle()),
        actions: [
          IconButton(
            tooltip: 'Pindai Ulang Printer & COM',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(dotMatrixPrintersProvider);
              ref.invalidate(dotMatrixComPortsProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 10),
            child: GlassCard(
              padding: const EdgeInsets.all(4),
              radius: 16,
              showShadow: false,
              child: TabBar(
                controller: _tabCtrl,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Colors.white,
                unselectedLabelColor: glass.textSecondary,
                indicator: BoxDecoration(
                  gradient: glass.primaryGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                tabs: const [
                  Tab(icon: Icon(Icons.cable_rounded, size: 17), text: 'Koneksi'),
                  Tab(
                    icon: Icon(Icons.description_outlined, size: 17),
                    text: 'Kertas',
                  ),
                  Tab(icon: Icon(Icons.image_outlined, size: 17), text: 'Logo'),
                  Tab(
                    icon: Icon(Icons.history_rounded, size: 17),
                    text: 'Template & Riwayat',
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _buildConnectionTab(context, settings, glass, hPad, isAdmin),
                _buildPaperTab(context, settings, glass, hPad, isAdmin),
                _buildLogoTab(context, settings, glass, hPad, isAdmin),
                _buildTemplateHistoryTab(context, settings, glass, hPad, isAdmin),
              ],
            ),
          ),
          // Sticky bottom bar: Pratinjau, Tes Cetak, Simpan
          Container(
            padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 16),
            decoration: BoxDecoration(
              color: glass.fillFor(LiquidGlassTier.dense),
              border: Border(
                top: BorderSide(color: glass.glassBorderColor),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GlassButton(
                    label: 'Pratinjau',
                    variant: GlassButtonVariant.secondary,
                    icon: Icons.preview_rounded,
                    expand: true,
                    onPressed: () {
                      final active = _collect(settings);
                      showDotMatrixPreviewDialog(
                        context,
                        model: NotaPrintModel.sampleReference(settings: active),
                        settingsOverride: active,
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlassButton(
                    label: 'Tes Cetak',
                    variant: GlassButtonVariant.secondary,
                    icon: Icons.print_outlined,
                    expand: true,
                    isLoading: _busy,
                    onPressed: _busy ? null : _testPrint,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GlassButton(
                    label: 'Simpan',
                    icon: Icons.save_rounded,
                    expand: true,
                    onPressed: isAdmin ? () => _save() : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionTab(
    BuildContext context,
    DotMatrixSettings s,
    LiquidGlassTheme glass,
    double hPad,
    bool isAdmin,
  ) {
    final printersAsync = ref.watch(dotMatrixPrintersProvider(_onlyEpson));
    final comAsync = ref.watch(dotMatrixComPortsProvider);

    return ListView(
      padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
      children: [
        if (!PlatformInfo.isWindows)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassCard(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Cetak langsung RAW ESC/P Epson LX-300+II aktif di Windows (.exe). Di perangkat ini Anda tetap bisa mengatur template & pratinjau PDF.',
                style: glass.captionStyle(color: glass.textPrimary),
              ),
            ),
          ),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mode Koneksi', style: glass.subtitleStyle()),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DotMatrixConnectionMode.values.map((m) {
                  return GlassStatusChip(
                    label: m.label,
                    selected: s.connectionMode == m,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(connectionMode: m)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text('Mode Mesin Cetak', style: glass.subtitleStyle()),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DotMatrixEngineMode.values.map((m) {
                  return GlassStatusChip(
                    label: m.label,
                    selected: s.engineMode == m,
                    compact: true,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(engineMode: m)),
                  );
                }).toList(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, color: glass.subtleDividerColor),
              ),
              if (s.connectionMode == DotMatrixConnectionMode.spoolerUsb) ...[
                Row(
                  children: [
                    Text(
                      'Daftar Printer Windows',
                      style: glass.bodyStyle(weight: FontWeight.w700),
                    ),
                    const Spacer(),
                    GlassStatusChip(
                      label: 'Hanya Epson',
                      selected: _onlyEpson,
                      compact: true,
                      onTap: () => setState(() => _onlyEpson = !_onlyEpson),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                printersAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Gagal scan printer: $e'),
                  data: (list) {
                    if (list.isEmpty) {
                      return Text(
                        _onlyEpson
                            ? 'Belum ada printer Epson LX-300 terdeteksi. Matikan filter "Hanya Epson" untuk melihat semua printer.'
                            : 'Tidak ada printer Windows terdeteksi.',
                        style: glass.captionStyle(),
                      );
                    }
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: list.map((p) {
                        final selected = _printerCtrl.text.trim().toLowerCase() ==
                            p.name.toLowerCase();
                        return GlassStatusChip.status(
                          label: '${p.name} (${p.portName} • ${p.statusLabel})',
                          color: p.isReady ? AppTheme.successColor : glass.danger,
                          selected: selected,
                          onTap: () => setState(() => _printerCtrl.text = p.name),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 12),
                GlassInput(
                  controller: _printerCtrl,
                  labelText: 'Nama Printer Utama',
                  hintText: 'EPSON LX-300+II ESC/P',
                  enabled: isAdmin,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Auto-match awalan EPSON LX-300* (saat pindah port USB)',
                    style: glass.bodyStyle(),
                  ),
                  value: s.prefixMatch,
                  onChanged: !isAdmin
                      ? null
                      : (v) => ref
                          .read(dotMatrixSettingsProvider.notifier)
                          .save(s.copyWith(prefixMatch: v)),
                ),
              ] else if (s.connectionMode == DotMatrixConnectionMode.lptDirect)
                GlassInput(
                  controller: _lptCtrl,
                  labelText: 'Port Parallel (LPT)',
                  hintText: 'LPT1',
                  enabled: isAdmin,
                )
              else if (s.connectionMode ==
                  DotMatrixConnectionMode.networkShareUnc)
                GlassInput(
                  controller: _uncCtrl,
                  labelText: 'Path Printer Share (UNC)',
                  hintText: r'\\NAMAPC\LX300',
                  enabled: isAdmin,
                )
              else ...[
                comAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Gagal scan COM: $e'),
                  data: (ports) => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ports
                        .map(
                          (c) => GlassStatusChip(
                            label: c.displayLabel,
                            selected:
                                _comCtrl.text.trim().toUpperCase() == c.portName,
                            onTap: () =>
                                setState(() => _comCtrl.text = c.portName),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: GlassInput(
                        controller: _comCtrl,
                        labelText: 'Port COM',
                        hintText: 'COM1',
                        enabled: isAdmin,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        key: ValueKey('dm_baud_${s.serialBaudRate}'),
                        initialValue: s.serialBaudRate,
                        decoration:
                            const InputDecoration(labelText: 'Baud Rate'),
                        items: const [9600, 19200, 38400]
                            .map((b) => DropdownMenuItem(value: b, child: Text('$b')))
                            .toList(),
                        onChanged: !isAdmin
                            ? null
                            : (v) {
                                if (v != null) {
                                  ref
                                      .read(dotMatrixSettingsProvider.notifier)
                                      .save(s.copyWith(serialBaudRate: v));
                                }
                              },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('dm_flow_${s.serialFlowControl}'),
                        initialValue: s.serialFlowControl,
                        decoration:
                            const InputDecoration(labelText: 'Flow Control'),
                        items: const [
                          DropdownMenuItem(value: 'xon_xoff', child: Text('XON/XOFF')),
                          DropdownMenuItem(value: 'dtr', child: Text('DTR/DSR')),
                          DropdownMenuItem(value: 'none', child: Text('None')),
                        ],
                        onChanged: !isAdmin
                            ? null
                            : (v) {
                                if (v != null) {
                                  ref
                                      .read(dotMatrixSettingsProvider.notifier)
                                      .save(s.copyWith(serialFlowControl: v));
                                }
                              },
                      ),
                    ),
                  ],
                ),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, color: glass.subtleDividerColor),
              ),
              GlassInput(
                controller: _backupCtrl,
                labelText: 'Printer Cadangan / Failover (Opsional)',
                hintText: r'Contoh: EPSON LX-300 #2 atau \\PC2\LX300',
                enabled: isAdmin,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Alihkan otomatis ke printer cadangan bila printer utama gagal',
                  style: glass.bodyStyle(),
                ),
                value: s.autoFailover,
                onChanged: !isAdmin
                    ? null
                    : (v) => ref
                        .read(dotMatrixSettingsProvider.notifier)
                        .save(s.copyWith(autoFailover: v)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaperTab(
    BuildContext context,
    DotMatrixSettings s,
    LiquidGlassTheme glass,
    double hPad,
    bool isAdmin,
  ) {
    return ListView(
      padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Profil Kertas Continuous Form', style: glass.subtitleStyle()),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DotMatrixPaperProfile.values.map((p) {
                  return GlassStatusChip(
                    label: p.label,
                    selected: s.paperProfile == p,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(paperProfile: p)),
                  );
                }).toList(),
              ),
              if (s.paperProfile == DotMatrixPaperProfile.p4Custom) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GlassInput(
                        controller: _customWCtrl,
                        labelText: 'Lebar (inci, 4–10)',
                        enabled: isAdmin,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GlassInput(
                        controller: _customHCtrl,
                        labelText: 'Tinggi (inci, 2–14)',
                        enabled: isAdmin,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<DotMatrixLpi>(
                      key: ValueKey('dm_lpi_${s.lpi.code}'),
                      initialValue: s.lpi,
                      decoration: const InputDecoration(labelText: 'Lines per Inch'),
                      items: DotMatrixLpi.values
                          .map((l) => DropdownMenuItem(value: l, child: Text(l.label)))
                          .toList(),
                      onChanged: !isAdmin
                          ? null
                          : (v) {
                              if (v != null) {
                                ref
                                    .read(dotMatrixSettingsProvider.notifier)
                                    .save(s.copyWith(lpi: v));
                              }
                            },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('dm_copies_${s.copies}'),
                      initialValue: s.copies,
                      decoration: const InputDecoration(labelText: 'Rangkap (NCR)'),
                      items: const [1, 2, 3, 4]
                          .map((c) => DropdownMenuItem(value: c, child: Text('$c rangkap')))
                          .toList(),
                      onChanged: !isAdmin
                          ? null
                          : (v) {
                              if (v != null) {
                                ref
                                    .read(dotMatrixSettingsProvider.notifier)
                                    .save(s.copyWith(copies: v));
                              }
                            },
                    ),
                  ),
                ],
              ),
              if (s.copies >= 3)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Saran: Sesuaikan tuas platen gap pada Epson LX-300+II ke posisi rangkap ${s.copies}. Double-strike (ESC G) aktif otomatis agar tembus jelas.',
                    style: glass.captionStyle(
                      color: glass.readableStatusTextColor(AppTheme.warningColor),
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'Offset TOF Vertikal: ${s.tofOffsetVerticalMm.toStringAsFixed(1)} mm',
                style: glass.captionStyle(weight: FontWeight.w700),
              ),
              Slider(
                min: -10,
                max: 10,
                divisions: 40,
                value: s.tofOffsetVerticalMm.clamp(-10, 10),
                onChanged: !isAdmin
                    ? null
                    : (v) => ref
                        .read(dotMatrixSettingsProvider.notifier)
                        .save(s.copyWith(tofOffsetVerticalMm: v)),
              ),
              Text(
                'Offset TOF Horizontal: ${s.tofOffsetHorizontalMm.toStringAsFixed(1)} mm',
                style: glass.captionStyle(weight: FontWeight.w700),
              ),
              Slider(
                min: -10,
                max: 10,
                divisions: 40,
                value: s.tofOffsetHorizontalMm.clamp(-10, 10),
                onChanged: !isAdmin
                    ? null
                    : (v) => ref
                        .read(dotMatrixSettingsProvider.notifier)
                        .save(s.copyWith(tofOffsetHorizontalMm: v)),
              ),
              const SizedBox(height: 8),
              Text('Perilaku Akhir Kertas', style: glass.bodyStyle(weight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DotMatrixEndBehavior.values.map((b) {
                  return GlassStatusChip(
                    label: b.label,
                    selected: s.endBehavior == b,
                    compact: true,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(endBehavior: b)),
                  );
                }).toList(),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Konfirmasi manual setelah cetak ("Nota tercetak benar?")',
                  style: glass.bodyStyle(),
                ),
                value: s.confirmAfterPrint,
                onChanged: !isAdmin
                    ? null
                    : (v) => ref
                        .read(dotMatrixSettingsProvider.notifier)
                        .save(s.copyWith(confirmAfterPrint: v)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLogoTab(
    BuildContext context,
    DotMatrixSettings s,
    LiquidGlassTheme glass,
    double hPad,
    bool isAdmin,
  ) {
    final previewAsync = ref.watch(dotMatrixLogoPreviewProvider);

    return ListView(
      padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Cetak logo pada nota',
                        style: glass.bodyStyle(weight: FontWeight.w700),
                      ),
                      value: s.enableLogo,
                      onChanged: !isAdmin
                          ? null
                          : (v) => ref
                              .read(dotMatrixSettingsProvider.notifier)
                              .save(s.copyWith(enableLogo: v)),
                    ),
                  ),
                  Expanded(
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Logo sudah preprint di kertas',
                        style: glass.bodyStyle(weight: FontWeight.w600),
                      ),
                      value: s.logoPreprinted,
                      onChanged: !isAdmin
                          ? null
                          : (v) => ref
                              .read(dotMatrixSettingsProvider.notifier)
                              .save(s.copyWith(logoPreprinted: v)),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  GlassButton(
                    label: 'Unggah Logo...',
                    variant: GlassButtonVariant.secondary,
                    icon: Icons.upload_rounded,
                    height: 40,
                    onPressed: !isAdmin ? null : _pickLogoFile,
                  ),
                  GlassButton(
                    label: 'Pakai Logo Asli CV Artha Techno',
                    variant: GlassButtonVariant.secondary,
                    icon: Icons.restore_rounded,
                    height: 40,
                    onPressed: !isAdmin
                        ? null
                        : () async {
                            EscpLogoEncoder.clearCache();
                            await ref
                                .read(dotMatrixSettingsProvider.notifier)
                                .save(s.copyWith(customLogoPath: ''));
                            ref.invalidate(dotMatrixLogoPreviewProvider);
                          },
                  ),
                  GlassButton(
                    label: 'Tes Cetak Logo',
                    icon: Icons.print_rounded,
                    height: 40,
                    onPressed: _busy ? null : _testLogoPrint,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lebar: ${s.effectiveLogoWidthMm.round()} mm (maks 80)',
                          style: glass.captionStyle(weight: FontWeight.w700),
                        ),
                        Slider(
                          min: 15,
                          max: 80,
                          divisions: 65,
                          value: s.effectiveLogoWidthMm,
                          onChanged: !isAdmin
                              ? null
                              : (v) => ref
                                  .read(dotMatrixSettingsProvider.notifier)
                                  .save(s.copyWith(logoWidthMm: v)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tinggi: ${s.effectiveLogoHeightMm.round()} mm (maks 34)',
                          style: glass.captionStyle(weight: FontWeight.w700),
                        ),
                        Slider(
                          min: 10,
                          max: 34,
                          divisions: 24,
                          value: s.effectiveLogoHeightMm,
                          onChanged: !isAdmin
                              ? null
                              : (v) => ref
                                  .read(dotMatrixSettingsProvider.notifier)
                                  .save(s.copyWith(logoHeightMm: v)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DotMatrixLogoQuality.values.map((q) {
                  return GlassStatusChip(
                    label: q.label,
                    selected: s.logoQuality == q,
                    compact: true,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(logoQuality: q)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DotMatrixDitherAlgo.values.map((d) {
                  return GlassStatusChip(
                    label: d.label,
                    selected: s.logoDither == d,
                    compact: true,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(logoDither: d)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ...DotMatrixLogoAlign.values.map(
                    (a) => GlassStatusChip(
                      label: 'Rata ${a.label}',
                      selected: s.logoAlign == a,
                      compact: true,
                      onTap: !isAdmin
                          ? null
                          : () => ref
                              .read(dotMatrixSettingsProvider.notifier)
                              .save(s.copyWith(logoAlign: a)),
                    ),
                  ),
                  ...DotMatrixLogoLayout.values.map(
                    (l) => GlassStatusChip(
                      label: l == DotMatrixLogoLayout.l1Top ? 'L1 (Atas)' : 'L2 (Kiri)',
                      selected: s.logoLayout == l,
                      compact: true,
                      onTap: !isAdmin
                          ? null
                          : () => ref
                              .read(dotMatrixSettingsProvider.notifier)
                              .save(s.copyWith(logoLayout: l)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Kontras: ${s.logoContrast >= 0 ? '+${s.logoContrast}' : s.logoContrast}%',
                style: glass.captionStyle(weight: FontWeight.w700),
              ),
              Slider(
                min: -50,
                max: 50,
                divisions: 20,
                value: s.logoContrast.toDouble(),
                onChanged: !isAdmin
                    ? null
                    : (v) => ref
                        .read(dotMatrixSettingsProvider.notifier)
                        .save(s.copyWith(logoContrast: v.round())),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Balik otomatis logo putih transparan menjadi hitam (direkomendasikan untuk logo CV Artha Techno)',
                  style: glass.captionStyle(color: glass.textPrimary, weight: FontWeight.w600),
                ),
                value: s.invertLightLogo,
                onChanged: !isAdmin
                    ? null
                    : (v) => ref
                        .read(dotMatrixSettingsProvider.notifier)
                        .save(s.copyWith(invertLightLogo: v)),
              ),
              const SizedBox(height: 10),
              Text('Pratinjau 1-Bit (ESC *)', style: glass.bodyStyle(weight: FontWeight.w700)),
              const SizedBox(height: 8),
              previewAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Gagal memuat pratinjau logo: $e'),
                data: (data) {
                  if (data.logo == null) {
                    return GlassCard(
                      padding: const EdgeInsets.all(14),
                      showShadow: false,
                      child: Text(
                        'Logo tidak aktif / mode preprint. Nota akan mencetak banner teks.',
                        style: glass.captionStyle(),
                      ),
                    );
                  }
                  final logo = data.logo!;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: glass.subtleDividerColor),
                        ),
                        child: Image.memory(
                          logo.previewPngBytes,
                          width: 240,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.none,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Resolusi: ${logo.widthDots}×${logo.heightDots} dot (${logo.stripCount} strip, ${logo.totalRawBytes} byte) • '
                        'Densitas hitam: ${logo.blackDensityPercent.toStringAsFixed(1)}%'
                        '${logo.autoInverted ? ' • Auto-inverted putih→hitam' : ''}',
                        style: glass.captionStyle(),
                      ),
                      for (final w in data.warnings)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Peringatan: $w',
                            style: glass.captionStyle(
                              color: glass.readableStatusTextColor(
                                AppTheme.warningColor,
                              ),
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTemplateHistoryTab(
    BuildContext context,
    DotMatrixSettings s,
    LiquidGlassTheme glass,
    double hPad,
    bool isAdmin,
  ) {
    final historyAsync = ref.watch(dotMatrixHistoryProvider);

    return ListView(
      padding: EdgeInsets.fromLTRB(hPad, 4, hPad, 24),
      children: [
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Header & Template Nota (Tanpa HPP/Laba)', style: glass.subtitleStyle()),
              const SizedBox(height: 10),
              GlassInput(controller: _companyCtrl, labelText: 'Nama Perusahaan', enabled: isAdmin),
              const SizedBox(height: 10),
              GlassInput(controller: _addressCtrl, labelText: 'Alamat', enabled: isAdmin),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: GlassInput(
                      controller: _phoneCtrl,
                      labelText: 'Telp / WA',
                      enabled: isAdmin,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassInput(
                      controller: _npwpCtrl,
                      labelText: 'NPWP (Opsional)',
                      enabled: isAdmin,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GlassInput(
                      controller: _locationCtrl,
                      labelText: 'Lokasi / Cabang',
                      enabled: isAdmin,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GlassInput(
                controller: _footerCtrl,
                labelText: 'Catatan Footer Nota',
                maxLines: 2,
                enabled: isAdmin,
              ),
              const SizedBox(height: 10),
              GlassInput(
                controller: _warrantyCtrl,
                labelText: 'Teks Garansi',
                enabled: isAdmin,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  GlassStatusChip(
                    label: 'Kolom Kode',
                    selected: s.showCodeColumn,
                    compact: true,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(showCodeColumn: !s.showCodeColumn)),
                  ),
                  GlassStatusChip(
                    label: 'Kolom Diskon',
                    selected: s.showDiscountColumn,
                    compact: true,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(showDiscountColumn: !s.showDiscountColumn)),
                  ),
                  GlassStatusChip(
                    label: 'Satuan',
                    selected: s.showUnitColumn,
                    compact: true,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(showUnitColumn: !s.showUnitColumn)),
                  ),
                  GlassStatusChip(
                    label: 'PPN (${s.ppnPercent.toStringAsFixed(0)}%)',
                    selected: s.showPpn,
                    compact: true,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(showPpn: !s.showPpn)),
                  ),
                  GlassStatusChip(
                    label: 'Kolom TTD',
                    selected: s.showSignature,
                    compact: true,
                    onTap: !isAdmin
                        ? null
                        : () => ref
                            .read(dotMatrixSettingsProvider.notifier)
                            .save(s.copyWith(showSignature: !s.showSignature)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Riwayat Cetak & Cetak Ulang (Retensi 90 Hari)', style: glass.subtitleStyle()),
        const SizedBox(height: 8),
        historyAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text('Gagal memuat riwayat: $e'),
          data: (list) {
            if (list.isEmpty) {
              return GlassCard(
                child: Text(
                  'Belum ada riwayat cetak Epson LX-300+II.',
                  style: glass.captionStyle(),
                ),
              );
            }
            return GlassCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < list.length.clamp(0, 40); i++) ...[
                    if (i > 0) Divider(height: 1, color: glass.subtleDividerColor),
                    ListTile(
                      title: Text(
                        '${list[i].docRef} • Ke-${list[i].printCount} (${list[i].status.label})',
                        style: glass.bodyStyle(weight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${AppFormatters.dateTime(list[i].timestamp)} • ${list[i].printerName.isEmpty ? '-' : list[i].printerName} • ${list[i].userName}'
                        '${list[i].errorMessage.isNotEmpty ? '\n${list[i].errorMessage}' : ''}',
                        style: glass.captionStyle(),
                      ),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          if (list[i].status == DotMatrixJobStatus.unconfirmed)
                            IconButton(
                              tooltip: 'Konfirmasi Tercetak Rapi',
                              icon: const Icon(Icons.check_circle_outline_rounded),
                              onPressed: () async {
                                await ref
                                    .read(dotMatrixServiceProvider)
                                    .confirmHistoryEntry(list[i].id);
                                ref.invalidate(dotMatrixHistoryProvider);
                              },
                            ),
                          if (list[i].model != null)
                            IconButton(
                              tooltip: 'Cetak Ulang (SALINAN)',
                              icon: Icon(Icons.refresh_rounded, color: glass.primaryAccent),
                              onPressed: () async {
                                final actor =
                                    ref.read(currentUserProvider)?.name ?? 'Kasir';
                                final res = await ref
                                    .read(dotMatrixServiceProvider)
                                    .reprintFromHistory(list[i], actor: actor);
                                ref.invalidate(dotMatrixHistoryProvider);
                                if (mounted) {
                                  showAppSnackBar(
                                    context,
                                    res.message,
                                    isError: !res.success,
                                  );
                                }
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
