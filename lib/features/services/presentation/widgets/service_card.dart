import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/liquid_glass_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/service_alarm_helper.dart';
import '../../../../core/widgets/glass/glass.dart';

/// Kartu ringkas satu unit servis bergaya Liquid Glass Biru Laut untuk Beranda dan Daftar Servis HP.
class ServiceCard extends StatelessWidget {
  const ServiceCard({
    super.key,
    required this.order,
    required this.onTap,
    this.onWhatsApp,
    this.onDelete,
  });

  final ServiceOrder order;
  final VoidCallback onTap;
  final VoidCallback? onWhatsApp;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    final status = ServiceStatus.fromCode(order.status);
    final statusColor = ServiceAlarmHelper.statusColor(status);
    final readableStatusColor = glass.readableStatusTextColor(statusColor);
    final alarm = ServiceAlarmHelper.activeAlarmFor(order);
    final displayCost =
        order.finalCost > 0 ? order.finalCost : order.estimatedCost;

    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: ikon perangkat + nama customer + status badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: glass.isDark ? 0.24 : 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  ServiceAlarmHelper.deviceIcon(order.deviceType),
                  color: readableStatusColor,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: glass.bodyStyle(weight: FontWeight.w800).copyWith(
                            fontSize: 15,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.deviceType} • ${order.brandModel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: glass.captionStyle(weight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              GlassStatusChip.status(
                label: status.label,
                color: statusColor,
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Keluhan / alasan cancel
          Text(
            status == ServiceStatus.dibatalkan && order.cancelReason.isNotEmpty
                ? 'Alasan cancel: ${order.cancelReason}'
                : 'Keluhan: ${order.complaint}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: glass.bodyStyle(
              color: status == ServiceStatus.dibatalkan
                  ? readableStatusColor
                  : glass.textPrimary,
            ).copyWith(fontSize: 12.8),
          ),

          const SizedBox(height: 10),

          // Baris alarm countdown atau tanggal tutup
          if (alarm != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: alarm.accentColor
                    .withValues(alpha: glass.isDark ? 0.22 : 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: alarm.accentColor.withValues(alpha: 0.32),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    alarm.isOverdue
                        ? Icons.warning_amber_rounded
                        : Icons.alarm_rounded,
                    size: 16,
                    color: glass.readableStatusTextColor(alarm.accentColor),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${alarm.shortLabel}: ${AppFormatters.dateTime(alarm.dueAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: glass.captionStyle(
                        color: glass.readableStatusTextColor(alarm.accentColor),
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    alarm.countdownText,
                    style: glass.captionStyle(
                      color: glass.readableStatusTextColor(alarm.accentColor),
                      weight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 10),

          // Footer: kode servis, biaya, tombol WA & hapus (Admin)
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${order.serviceCode} • ${AppFormatters.date(order.receivedAt)}',
                          style: glass.captionStyle(),
                        ),
                        if (AppFormatters.isProvisionalServiceCode(
                          order.serviceCode,
                        ))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD97706)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: const Color(0xFFD97706)
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              'Sementara',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: glass.readableStatusTextColor(
                                  const Color(0xFFB45309),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (displayCost > 0)
                      Text(
                        order.finalCost > 0
                            ? AppFormatters.rupiah(order.finalCost)
                            : 'Est. ${AppFormatters.rupiah(order.estimatedCost)}',
                        style: glass.bodyStyle(
                          color: glass.isDark
                              ? glass.sheenStart
                              : glass.primaryAccentDeep,
                          weight: FontWeight.w800,
                        ).copyWith(fontSize: 13),
                      ),
                  ],
                ),
              ),
              if (onWhatsApp != null)
                IconButton(
                  tooltip: 'Info Customer (WhatsApp)',
                  onPressed: onWhatsApp,
                  icon: Icon(
                    Icons.chat_outlined,
                    color: glass.readableStatusTextColor(
                      const Color(0xFF15803D),
                    ),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Hapus Servis (Admin)',
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color:
                        glass.isDark ? const Color(0xFFFCA5A5) : glass.danger,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
