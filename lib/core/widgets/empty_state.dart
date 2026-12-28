import 'package:flutter/material.dart';

import '../theme/liquid_glass_theme.dart';

/// Tampilan kosong standar (ikon + kalimat penjelas + satu tombol aksi opsional).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: glass.primaryAccent
                    .withValues(alpha: glass.isDark ? 0.25 : 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 38,
                color: glass.isDark ? glass.sheenStart : glass.primaryAccent,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: glass.subtitleStyle(weight: FontWeight.w700),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: glass.captionStyle(),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
