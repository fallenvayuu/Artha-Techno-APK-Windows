import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/service_alarm_helper.dart';

/// Pop-up peringatan penuh bergaya "DANGER" untuk Windows.
///
/// Latar merah solid (`#B42318`) tanpa efek kaca, muncul cepat `180 ms easeOut`,
/// ikon berdenyut, dan urutan tombol sesuai PRD:
/// **Lihat Detail**, **Ingatkan 1 Jam Lagi**, **Stop Alarm**.
class DangerAlarmOverlay extends StatefulWidget {
  const DangerAlarmOverlay({
    super.key,
    required this.alerts,
    required this.soundEnabled,
    required this.isTestAlarm,
    required this.isLoggedIn,
    required this.onViewDetail,
    required this.onSnoozeOne,
    required this.onSnoozeAll,
    required this.onToggleSound,
    required this.onDismissTest,
  });

  final List<ActiveServiceAlarm> alerts;
  final bool soundEnabled;
  final bool isTestAlarm;
  final bool isLoggedIn;
  final ValueChanged<ActiveServiceAlarm> onViewDetail;
  final ValueChanged<ActiveServiceAlarm> onSnoozeOne;
  final VoidCallback onSnoozeAll;
  final VoidCallback onToggleSound;
  final VoidCallback onDismissTest;

  @override
  State<DangerAlarmOverlay> createState() => _DangerAlarmOverlayState();
}

class _DangerAlarmOverlayState extends State<DangerAlarmOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _enterCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..forward();
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final overdueCount = widget.alerts.where((a) => a.isOverdue).length;
    final dueSoonCount = widget.alerts.length - overdueCount;

    final headerTitle = widget.isTestAlarm && widget.alerts.isEmpty
        ? 'SIMULASI ALARM DANGER'
        : (overdueCount > 0 && dueSoonCount > 0
            ? '$overdueCount Lewat Batas • $dueSoonCount Mendekati Batas'
            : overdueCount > 0
                ? '$overdueCount Servis Melewati Batas Waktu!'
                : '$dueSoonCount Servis Mendekati Batas Waktu!');

    final enterCurve = CurvedAnimation(
      parent: _enterCtrl,
      curve: Curves.easeOut,
    );

    return Material(
      color: Colors.transparent,
      child: FadeTransition(
        opacity: enterCurve,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.98, end: 1.0).animate(enterCurve),
          child: Container(
            // Latar merah solid tanpa efek kaca sesuai PRD.
            decoration: const BoxDecoration(
              color: Color(0xFFB42318),
              border: Border.fromBorderSide(
                BorderSide(color: Color(0xFFFDE047), width: 4),
              ),
            ),
            child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header bahaya
                    Row(
                      children: [
                        AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (context, icon) {
                            return Transform.scale(
                              scale: 0.94 + (_pulseCtrl.value * 0.12),
                              child: icon,
                            );
                          },
                          child: Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFFDE047),
                                width: 3,
                              ),
                            ),
                            child: const Icon(
                              Icons.warning_amber_rounded,
                              size: 44,
                              color: Color(0xFFFDE047),
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFDE047),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'DANGER • PERINGATAN SERVIS CV ARTHA TECHNO',
                                  style: TextStyle(
                                    color: Color(0xFF450A0A),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                headerTitle,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 28,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.isLoggedIn
                                    ? 'Alarm akan berhenti otomatis setelah status servis diubah ke Sudah Diambil atau Cancel.'
                                    : 'Klik "Lihat Detail" lalu masukkan PIN untuk langsung membuka & menindaklanjuti servis.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Daftar gabungan seluruh alarm aktif
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        padding: const EdgeInsets.all(14),
                        child: widget.isTestAlarm && widget.alerts.isEmpty
                            ? _buildTestPlaceholder()
                            : ListView.separated(
                                itemCount: widget.alerts.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) {
                                  final alarm = widget.alerts[i];
                                  return _DangerAlertCard(
                                    alarm: alarm,
                                    onViewDetail: () =>
                                        widget.onViewDetail(alarm),
                                    onSnoozeOne: () =>
                                        widget.onSnoozeOne(alarm),
                                  );
                                },
                              ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Footer aksi utama — urutan PRD: Lihat detail, Ingatkan lagi, Stop alarm
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        if (widget.alerts.isNotEmpty)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFFDE047),
                              foregroundColor: const Color(0xFF450A0A),
                              minimumSize: const Size(170, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () =>
                                widget.onViewDetail(widget.alerts.first),
                            icon: const Icon(Icons.visibility_rounded),
                            label: const Text(
                              'Lihat Detail',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        if (widget.alerts.isNotEmpty)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF7F1D1D),
                              minimumSize: const Size(210, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: widget.onSnoozeAll,
                            icon: const Icon(Icons.snooze_rounded),
                            label: const Text(
                              'Ingatkan 1 Jam Lagi',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        if (widget.isTestAlarm && widget.alerts.isEmpty)
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF7F1D1D),
                              minimumSize: const Size(190, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: widget.onDismissTest,
                            icon: const Icon(Icons.stop_circle_outlined),
                            label: const Text(
                              'Stop Alarm',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          )
                        else
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(
                                color: Colors.white,
                                width: 1.5,
                              ),
                              minimumSize: const Size(170, 50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: widget.onToggleSound,
                            icon: Icon(
                              widget.soundEnabled
                                  ? Icons.stop_circle_outlined
                                  : Icons.volume_off_rounded,
                            ),
                            label: Text(
                              widget.soundEnabled
                                  ? 'Stop Alarm'
                                  : 'Alarm Dibisukan',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
        ),
      ),
    );
  }

  Widget _buildTestPlaceholder() {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 640),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.warning_rounded, color: Color(0xFFB91C1C), size: 30),
                SizedBox(width: 10),
                Text(
                  'LPTP-TEST-0001 • CONTOH SIMULASI',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: Color(0xFF991B1B),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10),
            Text(
              'Budi Santoso (0812-3456-7890) — Laptop Asus VivoBook A416',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            SizedBox(height: 4),
            Text(
              'Status: Pengerjaan • Alarm Pengerjaan (7 Hari) • Lewat 2 hari',
              style: TextStyle(color: Color(0xFF7F1D1D)),
            ),
            SizedBox(height: 10),
            Text(
              'Ini hanya simulasi tampilan & suara alarm DANGER di PC. '
              'Tidak ada data servis asli yang diubah.',
              style: TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}

class _DangerAlertCard extends StatelessWidget {
  const _DangerAlertCard({
    required this.alarm,
    required this.onViewDetail,
    required this.onSnoozeOne,
  });

  final ActiveServiceAlarm alarm;
  final VoidCallback onViewDetail;
  final VoidCallback onSnoozeOne;

  @override
  Widget build(BuildContext context) {
    final order = alarm.order;
    final status = ServiceStatus.fromCode(order.status);
    final phone =
        order.customerPhone.trim().isEmpty ? '-' : order.customerPhone.trim();
    final delayBadgeColor =
        alarm.isOverdue ? const Color(0xFFB91C1C) : const Color(0xFFD97706);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: delayBadgeColor.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: delayBadgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              alarm.isOverdue
                  ? Icons.warning_rounded
                  : Icons.alarm_on_rounded,
              color: delayBadgeColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      order.serviceCode,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    if (AppFormatters.isProvisionalServiceCode(
                        order.serviceCode))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: const Color(0xFFD97706),
                          ),
                        ),
                        child: const Text(
                          'Sementara',
                          style: TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 10.8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: delayBadgeColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        alarm.isOverdue
                            ? 'TERLAMBAT: ${alarm.countdownText}'
                            : 'MENDEKATI: ${alarm.countdownText}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: ServiceAlarmHelper.statusColor(status)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        status.label,
                        style: TextStyle(
                          color: ServiceAlarmHelper.statusColor(status),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${order.customerName}  •  HP/WA: $phone',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${order.deviceType} ${order.brandModel}  •  ${alarm.kind.label}  •  Tenggat: ${AppFormatters.dateTime(alarm.dueAt)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0F4C81),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(150, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                onPressed: onViewDetail,
                icon: const Icon(Icons.visibility_rounded, size: 17),
                label: const Text(
                  'Lihat Detail',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF991B1B),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: onSnoozeOne,
                icon: const Icon(Icons.snooze_rounded, size: 16),
                label: const Text(
                  'Tunda 1 Jam',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
