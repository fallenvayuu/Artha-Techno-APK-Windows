import 'package:flutter/material.dart';

import '../../theme/liquid_glass_theme.dart';

/// Transisi halaman dan dialog konsisten sesuai tabel animasi PRD Liquid Glass.
class GlassTransitions {
  GlassTransitions._();

  /// Buka detail servis:
  /// - Windows (>= 900 px): panel geser dari kanan (`300 ms easeOutCubic`).
  /// - HP: geser penuh (`300 ms easeOutCubic`).
  /// - Kurangi gerak aktif: pudar `100 ms`.
  static Route<T> detailRoute<T>(BuildContext context, Widget page) {
    final glass = LiquidGlassTheme.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final duration = glass.motionDuration(
      context,
      glass.detailTransitionDuration,
    );

    return PageRouteBuilder<T>(
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (context, animation, _, child) {
        if (reduced) {
          return FadeTransition(opacity: animation, child: child);
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.08, 0),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }

  /// Dialog skala `0,96 -> 1,0` sambil muncul + latar meredup (`220 ms easeOutCubic`).
  static Future<T?> showScaleDialog<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
  }) {
    final glass = LiquidGlassTheme.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final duration = glass.motionDuration(
      context,
      glass.dialogTransitionDuration,
    );

    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: glass.isDark ? 0.56 : 0.38),
      transitionDuration: duration,
      pageBuilder: (ctx, _, __) => builder(ctx),
      transitionBuilder: (ctx, anim, _, child) {
        if (reduced) {
          return FadeTransition(opacity: anim, child: child);
        }
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

/// Muncul berurutan untuk kartu (jeda 40 ms, maksimal 6 kartu, 250 ms easeOutCubic).
class GlassStaggeredItem extends StatefulWidget {
  const GlassStaggeredItem({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<GlassStaggeredItem> createState() => _GlassStaggeredItemState();
}

class _GlassStaggeredItemState extends State<GlassStaggeredItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final glass = LiquidGlassTheme.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (reduced) {
      _controller.value = 1.0;
      return;
    }

    _controller.duration = glass.cardStaggerDuration;
    final clampedIndex = widget.index.clamp(0, 5);
    final delay = glass.cardStaggerInterval * clampedIndex;
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        final v = curved.value;
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 10 * (1.0 - v)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Transisi perpindahan halaman menu yang:
/// - Mempertahankan posisi gulir dan filter lewat [IndexedStack].
/// - Halaman baru memudar masuk sambil naik `12 px` (`250 ms easeOutCubic`).
/// - Klik cepat berturut-turut langsung menuju halaman terakhir tanpa antrean.
class GlassPageTransitionShell extends StatefulWidget {
  const GlassPageTransitionShell({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<GlassPageTransitionShell> createState() =>
      _GlassPageTransitionShellState();
}

class _GlassPageTransitionShellState extends State<GlassPageTransitionShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final glass = LiquidGlassTheme.of(context);
    _controller.duration = glass.motionDuration(
      context,
      glass.menuTransitionDuration,
    );
  }

  @override
  void didUpdateWidget(covariant GlassPageTransitionShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      final glass = LiquidGlassTheme.of(context);
      _controller.duration = glass.motionDuration(
        context,
        glass.menuTransitionDuration,
      );
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) {
        final v = curved.value;
        return Opacity(
          opacity: (0.25 + 0.75 * v).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, reduced ? 0 : 12.0 * (1.0 - v)),
            child: child,
          ),
        );
      },
      child: IndexedStack(
        index: widget.index,
        children: widget.children,
      ),
    );
  }
}
