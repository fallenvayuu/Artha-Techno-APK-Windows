import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/liquid_glass_theme.dart';
import '../../../core/utils/service_alarm_helper.dart';
import '../../../core/widgets/glass/glass.dart';

/// Halaman contoh (Stage 2 PRD) untuk mencoba seluruh 7 komponen Liquid Glass,
/// slider "Kejernihan kaca", Mode Gelap, dan Mode Hemat tanpa mengubah layar produksi.
class LiquidGlassShowcasePage extends StatefulWidget {
  const LiquidGlassShowcasePage({
    super.key,
    this.initialDarkMode = false,
    this.initialPowerSaving = false,
    this.initialClarity = 0.5,
    this.initialShowEmptyTable = false,
    this.initialSelectedRow = 1,
  });

  final bool initialDarkMode;
  final bool initialPowerSaving;
  final double initialClarity;
  final bool initialShowEmptyTable;
  final int? initialSelectedRow;

  @override
  State<LiquidGlassShowcasePage> createState() =>
      _LiquidGlassShowcasePageState();
}

class _ShowcaseOrder {
  const _ShowcaseOrder(
    this.code,
    this.customer,
    this.device,
    this.status,
    this.cost,
  );

  final String code;
  final String customer;
  final String device;
  final ServiceStatus status;
  final String cost;
}

class _LiquidGlassShowcasePageState extends State<LiquidGlassShowcasePage> {
  static const List<GlassNavItem> _sidebarItems = [
    GlassNavItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      label: 'Beranda',
    ),
    GlassNavItem(
      icon: Icons.build_circle_outlined,
      selectedIcon: Icons.build_circle_rounded,
      label: 'Daftar Servis',
    ),
    GlassNavItem(
      icon: Icons.alarm_outlined,
      selectedIcon: Icons.alarm_rounded,
      label: 'Jadwal & Alarm',
      badgeCount: 2,
    ),
    GlassNavItem(
      icon: Icons.assessment_outlined,
      selectedIcon: Icons.assessment_rounded,
      label: 'Laporan',
    ),
    GlassNavItem(
      icon: Icons.print_outlined,
      selectedIcon: Icons.print_rounded,
      label: 'Printer Kasir',
    ),
    GlassNavItem(
      icon: Icons.archive_outlined,
      selectedIcon: Icons.archive_rounded,
      label: 'Arsip Lama',
    ),
    GlassNavItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: 'Pengaturan',
    ),
  ];

  static const List<_ShowcaseOrder> _sampleOrders = [
    _ShowcaseOrder(
      'LPTP-001',
      'Pelanggan A',
      'Laptop Acer Aspire',
      ServiceStatus.selesai,
      'Rp 250.000',
    ),
    _ShowcaseOrder(
      'PRNT-001',
      'Pelanggan B',
      'Printer Epson L3110',
      ServiceStatus.pengerjaan,
      'Rp 175.000',
    ),
    _ShowcaseOrder(
      'LPTP-002',
      'Pelanggan C',
      'Laptop Lenovo K14',
      ServiceStatus.diterima,
      'Est. Rp 150.000',
    ),
    _ShowcaseOrder(
      'KOMP-001',
      'Pelanggan D',
      'PC Rakitan Core i5',
      ServiceStatus.prosesCek,
      'Rp 0',
    ),
    _ShowcaseOrder(
      'LPTP-003',
      'Pelanggan E',
      'Laptop Asus VivoBook',
      ServiceStatus.sudahDiambil,
      'Rp 320.000',
    ),
    _ShowcaseOrder(
      'LAIN-001',
      'Pelanggan F',
      'UPS APC 650VA',
      ServiceStatus.dibatalkan,
      'Rp 0',
    ),
    _ShowcaseOrder(
      'PRNT-002',
      'Pelanggan G',
      'Printer Canon G2010',
      ServiceStatus.pengerjaan,
      'Rp 190.000',
    ),
    _ShowcaseOrder(
      'LPTP-004',
      'Pelanggan H',
      'Laptop HP Pavilion',
      ServiceStatus.selesai,
      'Rp 410.000',
    ),
  ];

  late bool _darkMode = widget.initialDarkMode;
  late bool _powerSaving = widget.initialPowerSaving;
  late double _clarity = widget.initialClarity;
  late bool _showEmptyTable = widget.initialShowEmptyTable;
  late int? _selectedRow = widget.initialSelectedRow;

  int _sidebarIndex = 1;
  int _mobileIndex = 1;
  int _filterIndex = 0;
  bool _buttonLoading = false;
  final _searchController = TextEditingController();
  final _focusInputController = TextEditingController(text: 'LPTP-001');
  final _errorInputController = TextEditingController(text: 'abc');

  @override
  void dispose() {
    _searchController.dispose();
    _focusInputController.dispose();
    _errorInputController.dispose();
    super.dispose();
  }

  List<_ShowcaseOrder> get _filteredOrders {
    if (_showEmptyTable) return const [];
    final q = _searchController.text.trim().toLowerCase();
    return _sampleOrders.where((o) {
      if (_filterIndex == 1 && o.status != ServiceStatus.diterima) return false;
      if (_filterIndex == 2 && o.status != ServiceStatus.pengerjaan) {
        return false;
      }
      if (_filterIndex == 3 && o.status != ServiceStatus.selesai) return false;
      if (q.isEmpty) return true;
      return o.code.toLowerCase().contains(q) ||
          o.customer.toLowerCase().contains(q) ||
          o.device.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = _darkMode
        ? AppTheme.liquidDarkTheme(
            clarity: _clarity,
            powerSaving: _powerSaving,
          )
        : AppTheme.liquidLightTheme(
            clarity: _clarity,
            powerSaving: _powerSaving,
          );

    return Theme(
      data: theme,
      child: Builder(
        builder: (context) {
          final isWide = MediaQuery.sizeOf(context).width >= 900;
          final glass = LiquidGlassTheme.of(context);
          final blurCount = _powerSaving ? 0 : (isWide ? 1 : 2);

          return LiquidGlassBackdrop(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                bottom: false,
                child: isWide
                    ? _buildDesktopLayout(context, glass, blurCount)
                    : _buildMobileLayout(context, glass, blurCount),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDesktopLayout(
    BuildContext context,
    LiquidGlassTheme glass,
    int blurCount,
  ) {
    return Row(
      children: [
        GlassSidebar(
          items: _sidebarItems,
          selectedIndex: _sidebarIndex,
          dividerBeforeIndex: 6,
          onSelected: (idx) => setState(() => _sidebarIndex = idx),
          header: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF04162B),
                            LiquidGlassTheme.deepOceanBlue,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Image.asset(
                        'assets/images/logo_artha_techno.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppConstants.appName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: glass.subtitleStyle().copyWith(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          Text(
                            'Preview Tahap 1–2',
                            style: glass.captionStyle().copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GlassButton(
                  label: 'Servis Baru',
                  icon: Icons.add_rounded,
                  expand: true,
                  onPressed: () {},
                ),
              ],
            ),
          ),
          footer: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
            child: GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              radius: 14,
              showShadow: false,
              child: Row(
                children: [
                  Icon(
                    Icons.blur_on_rounded,
                    size: 16,
                    color: _powerSaving ? glass.textSecondary : glass.sheenEnd,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Blur aktif: $blurCount / 2',
                      style: glass.captionStyle(
                        color: glass.textPrimary,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.all(glass.pagePaddingDesktop),
            child: _buildMainContent(
              context,
              glass,
              isWide: true,
              blurCount: blurCount,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(
    BuildContext context,
    LiquidGlassTheme glass,
    int blurCount,
  ) {
    return Stack(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            glass.pagePaddingMobile,
            glass.pagePaddingMobile,
            glass.pagePaddingMobile,
            0,
          ),
          child: _buildMainContent(
            context,
            glass,
            isWide: false,
            blurCount: blurCount,
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: GlassBottomBar(
            items: GlassBottomBar.defaultMobileItems,
            selectedIndex: _mobileIndex,
            onSelected: (idx) => setState(() => _mobileIndex = idx),
          ),
        ),
      ],
    );
  }

  Widget _buildMainContent(
    BuildContext context,
    LiquidGlassTheme glass, {
    required bool isWide,
    required int blurCount,
  }) {
    final orders = _filteredOrders;
    final filterLabels = ['Semua', 'Baru masuk', 'Dikerjakan', 'Selesai'];

    return SingleChildScrollView(
      padding: EdgeInsets.only(bottom: isWide ? 12 : 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header halaman
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Daftar Servis', style: glass.titleStyle()),
                    const SizedBox(height: 2),
                    Text(
                      'Halaman contoh 7 komponen Liquid Glass Biru Laut • BackdropFilter: $blurCount/2',
                      style: glass.captionStyle(),
                    ),
                  ],
                ),
              ),
              if (isWide)
                GlassButton(
                  label: 'Tambah Servis',
                  icon: Icons.add_rounded,
                  onPressed: () {},
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Kontrol tema interaktif (slider kejernihan, mode gelap, mode hemat)
          GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Wrap(
              spacing: 20,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: isWide ? 270 : double.infinity,
                  child: Row(
                    children: [
                      Text(
                        'Kejernihan kaca',
                        style: glass.captionStyle(
                          color: glass.textPrimary,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: _clarity,
                          onChanged: _powerSaving
                              ? null
                              : (v) => setState(() => _clarity = v),
                          activeColor: glass.primaryAccent,
                        ),
                      ),
                      Text(
                        '${(_clarity * 100).round()}%',
                        style: glass.captionStyle(
                          color: glass.textPrimary,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                _TogglePill(
                  label: 'Mode gelap',
                  value: _darkMode,
                  onChanged: (v) => setState(() => _darkMode = v),
                ),
                _TogglePill(
                  label: 'Mode hemat',
                  value: _powerSaving,
                  onChanged: (v) => setState(() => _powerSaving = v),
                ),
                _TogglePill(
                  label: 'Tabel kosong',
                  value: _showEmptyTable,
                  onChanged: (v) => setState(() => _showEmptyTable = v),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 3 Kartu ringkasan (GlassCard + angka tabular)
          Row(
            children: [
              Expanded(
                child: _SummaryStatCard(
                  label: 'Masuk',
                  value: '2',
                  accent: glass.primaryAccent,
                  onTap: () {},
                ),
              ),
              SizedBox(width: glass.cardGap),
              Expanded(
                child: _SummaryStatCard(
                  label: 'Dikerjakan',
                  value: '2',
                  accent: glass.sheenEnd,
                  onTap: () {},
                ),
              ),
              SizedBox(width: glass.cardGap),
              Expanded(
                child: _SummaryStatCard(
                  label: 'Mendekati batas',
                  value: '1',
                  accent: glass.danger,
                  onTap: () {},
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Tombol & Input showcase
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tombol & Input',
                  style: glass.subtitleStyle(),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    GlassButton(
                      label: 'Simpan Servis',
                      icon: Icons.check_rounded,
                      onPressed: () {},
                    ),
                    GlassButton(
                      label: 'Ekspor PDF',
                      variant: GlassButtonVariant.secondary,
                      icon: Icons.picture_as_pdf_outlined,
                      onPressed: () {},
                    ),
                    GlassButton(
                      label: 'Hapus',
                      variant: GlassButtonVariant.danger,
                      icon: Icons.delete_outline_rounded,
                      onPressed: () {},
                    ),
                    GlassButton(
                      label: 'Memuat',
                      isLoading: true,
                      onPressed: () {},
                    ),
                    const GlassButton(
                      label: 'Nonaktif',
                      onPressed: null,
                    ),
                    GlassButton(
                      label: _buttonLoading ? 'Stop Loading' : 'Tes Loading',
                      variant: GlassButtonVariant.secondary,
                      isLoading: _buttonLoading,
                      onPressed: () {
                        setState(() => _buttonLoading = !_buttonLoading);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: GlassInput.search(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          onClear: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GlassInput(
                          controller: _focusInputController,
                          hintText: 'Kode unit',
                          prefixIcon: Icons.qr_code_rounded,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GlassInput(
                          controller: _errorInputController,
                          hintText: 'Nomor HP',
                          errorText: 'Nomor HP wajib angka',
                        ),
                      ),
                    ],
                  )
                else ...[
                  GlassInput.search(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    onClear: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  ),
                  const SizedBox(height: 10),
                  GlassInput(
                    controller: _errorInputController,
                    hintText: 'Nomor HP',
                    errorText: 'Nomor HP wajib angka',
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Chip filter & seluruh warna status
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < filterLabels.length; i++)
                GlassStatusChip(
                  label: filterLabels[i],
                  selected: _filterIndex == i,
                  onTap: () => setState(() => _filterIndex = i),
                ),
            ],
          ),

          const SizedBox(height: 10),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final status in ServiceStatus.values)
                GlassStatusChip.status(
                  label: status.label,
                  color: ServiceAlarmHelper.statusColor(status),
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Tabel data dengan sticky header + blur (baris 52 px)
          SizedBox(
            height: 316,
            child: GlassDataTable<_ShowcaseOrder>(
              items: orders,
              selectedIndex: _selectedRow,
              onRowTap: (_, idx) => setState(() => _selectedRow = idx),
              emptyIcon: Icons.search_off_rounded,
              emptyMessage: 'Tidak ada servis yang cocok dengan filter saat ini.',
              emptyActionLabel: 'Tampilkan Contoh',
              onEmptyAction: () => setState(() => _showEmptyTable = false),
              minWidth: isWide ? null : 640,
              columns: [
                GlassTableColumn<_ShowcaseOrder>(
                  label: 'Kode',
                  width: 112,
                  cellBuilder: (ctx, item, _) => Text(
                    item.code,
                    style: glass.bodyStyle(weight: FontWeight.w700),
                  ),
                ),
                GlassTableColumn<_ShowcaseOrder>(
                  label: 'Pelanggan (data contoh)',
                  flex: 2,
                  cellBuilder: (ctx, item, _) => Text(
                    item.customer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GlassTableColumn<_ShowcaseOrder>(
                  label: 'Unit',
                  flex: 2,
                  cellBuilder: (ctx, item, _) => Text(
                    item.device,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: glass.bodyStyle(color: glass.textSecondary),
                  ),
                ),
                GlassTableColumn<_ShowcaseOrder>(
                  label: 'Status',
                  width: 152,
                  cellBuilder: (ctx, item, _) => GlassStatusChip.status(
                    label: item.status.label,
                    color: ServiceAlarmHelper.statusColor(item.status),
                  ),
                ),
                GlassTableColumn<_ShowcaseOrder>(
                  label: 'Biaya',
                  width: 120,
                  alignment: Alignment.centerRight,
                  cellBuilder: (ctx, item, _) => Text(
                    item.cost,
                    style: glass.bodyStyle(weight: FontWeight.w600),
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

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
    required this.label,
    required this.value,
    required this.accent,
    this.onTap,
  });

  final String label;
  final String value;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return GlassCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: glass.captionStyle(weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: glass.statStyle(
              color: glass.isDark ? glass.textPrimary : accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _TogglePill extends StatelessWidget {
  const _TogglePill({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: glass.captionStyle(
            color: glass.textPrimary,
            weight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 6),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeTrackColor: glass.primaryAccent,
        ),
      ],
    );
  }
}
