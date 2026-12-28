import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/liquid_glass_theme.dart';
import '../../../core/utils/platform_info.dart';
import '../../../core/widgets/glass/glass.dart';
import '../providers/auth_provider.dart';

/// Halaman Login PIN bergaya Liquid Glass Biru Laut dengan dukungan multi-pengguna,
/// logo asli CV Artha Techno, keypad kaca 64 px, titik PIN toska, dan efek getar
/// horizontal 200 ms saat PIN salah. Keyboard angka PC tetap berfungsi.
class LoginPinPage extends ConsumerStatefulWidget {
  const LoginPinPage({super.key});

  @override
  ConsumerState<LoginPinPage> createState() => _LoginPinPageState();
}

class _LoginPinPageState extends ConsumerState<LoginPinPage>
    with SingleTickerProviderStateMixin {
  final _focusNode = FocusNode();
  late final AnimationController _shakeCtrl;

  String _pin = '';
  bool _isSubmitting = false;
  String? _errorMessage;

  static const int _maxPinLength = 6;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _triggerShake() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    _shakeCtrl.forward(from: 0.0);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final label = key.keyLabel;
    if (label.length == 1 && RegExp(r'^[0-9]$').hasMatch(label)) {
      _onDigit(label);
      return KeyEventResult.handled;
    }
    final numpadMap = <LogicalKeyboardKey, String>{
      LogicalKeyboardKey.numpad0: '0',
      LogicalKeyboardKey.numpad1: '1',
      LogicalKeyboardKey.numpad2: '2',
      LogicalKeyboardKey.numpad3: '3',
      LogicalKeyboardKey.numpad4: '4',
      LogicalKeyboardKey.numpad5: '5',
      LogicalKeyboardKey.numpad6: '6',
      LogicalKeyboardKey.numpad7: '7',
      LogicalKeyboardKey.numpad8: '8',
      LogicalKeyboardKey.numpad9: '9',
    };
    final mapped = numpadMap[key];
    if (mapped != null) {
      _onDigit(mapped);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.backspace) {
      _onBackspace();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.delete) {
      _onClear();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _submit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onDigit(String digit) {
    if (_isSubmitting || _pin.length >= _maxPinLength) return;
    setState(() {
      _pin += digit;
      _errorMessage = null;
    });
  }

  void _onBackspace() {
    if (_isSubmitting || _pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _errorMessage = null;
    });
  }

  void _onClear() {
    if (_isSubmitting) return;
    setState(() {
      _pin = '';
      _errorMessage = null;
    });
  }

  Future<void> _submit() async {
    if (_pin.length < 4) {
      setState(() => _errorMessage = 'Masukkan minimal 4 digit PIN');
      _triggerShake();
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final success =
          await ref.read(currentUserProvider.notifier).loginWithPin(_pin);
      if (!success && mounted) {
        setState(() {
          _pin = '';
          _errorMessage = 'PIN tidak cocok atau akun nonaktif.';
        });
        _triggerShake();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _errorMessage = 'Gagal memeriksa PIN: $e');
        _triggerShake();
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: GlassCard(
                  radius: glass.panelRadius,
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Logo asli CV Artha Techno dipertahankan
                      Container(
                        width: 72,
                        height: 72,
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF04162B),
                              LiquidGlassTheme.deepOceanBlue,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1.2,
                          ),
                          boxShadow: glass.powerSaving
                              ? null
                              : [
                                  BoxShadow(
                                    color: glass.primaryAccent
                                        .withValues(alpha: 0.28),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                        ),
                        child: Image.asset(
                          'assets/images/logo_artha_techno.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        AppConstants.appName,
                        textAlign: TextAlign.center,
                        style: glass.titleStyle().copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppConstants.appSubtitle,
                        textAlign: TextAlign.center,
                        style: glass.captionStyle(
                          color: glass.textSecondary,
                          weight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        'Masukkan PIN Anda',
                        style: glass.subtitleStyle().copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 14),

                      // Indikator titik PIN beraksen toska + getar 200 ms saat salah
                      AnimatedBuilder(
                        animation: _shakeCtrl,
                        builder: (context, child) {
                          final t = _shakeCtrl.value;
                          final dx = math.sin(t * math.pi * 4) *
                              (1.0 - t) *
                              10.0;
                          return Transform.translate(
                            offset: Offset(dx, 0),
                            child: child,
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_maxPinLength, (index) {
                            final filled = index < _pin.length;
                            final hasErr = _errorMessage != null;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              margin: const EdgeInsets.symmetric(horizontal: 7),
                              width: filled ? 18 : 14,
                              height: filled ? 18 : 14,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: filled ? glass.sheenGradient : null,
                                border: Border.all(
                                  color: hasErr
                                      ? glass.danger
                                      : filled
                                          ? glass.sheenEnd
                                          : glass.textSecondary
                                              .withValues(alpha: 0.45),
                                  width: 2,
                                ),
                                boxShadow: filled && !glass.powerSaving
                                    ? [
                                        BoxShadow(
                                          color: glass.sheenStart
                                              .withValues(alpha: 0.45),
                                          blurRadius: 8,
                                        ),
                                      ]
                                    : null,
                              ),
                            );
                          }),
                        ),
                      ),

                      const SizedBox(height: 10),
                      SizedBox(
                        height: 20,
                        child: _errorMessage != null
                            ? Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: glass.captionStyle(
                                  color: glass.isDark
                                      ? const Color(0xFFFCA5A5)
                                      : glass.danger,
                                  weight: FontWeight.w700,
                                ),
                              )
                            : Text(
                                'Default: Admin ${AppConstants.defaultAdminPin} • Karyawan ${AppConstants.defaultStaffPin}',
                                textAlign: TextAlign.center,
                                style: glass.captionStyle().copyWith(
                                      fontSize: 11.2,
                                    ),
                              ),
                      ),

                      const SizedBox(height: 20),

                      // Keypad kaca 64 px
                      _buildKeyRow(['1', '2', '3']),
                      const SizedBox(height: 10),
                      _buildKeyRow(['4', '5', '6']),
                      const SizedBox(height: 10),
                      _buildKeyRow(['7', '8', '9']),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _PinActionKey(
                              label: 'Hapus',
                              icon: Icons.backspace_outlined,
                              onTap: _onBackspace,
                              onLongPress: _onClear,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PinDigitKey(
                              digit: '0',
                              onTap: () => _onDigit('0'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PinSubmitKey(
                              isSubmitting: _isSubmitting,
                              onTap: _isSubmitting ? null : _submit,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        PlatformInfo.isWindows
                            ? 'Offline-first • Sinkron real-time HP & PC (bisa ketik keyboard)'
                            : 'Offline-first • Sinkron real-time di ke-2 HP',
                        textAlign: TextAlign.center,
                        style: glass.captionStyle().copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeyRow(List<String> digits) {
    return Row(
      children: [
        for (int i = 0; i < digits.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _PinDigitKey(
              digit: digits[i],
              onTap: () => _onDigit(digits[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _PinDigitKey extends StatefulWidget {
  const _PinDigitKey({required this.digit, required this.onTap});

  final String digit;
  final VoidCallback onTap;

  @override
  State<_PinDigitKey> createState() => _PinDigitKeyState();
}

class _PinDigitKeyState extends State<_PinDigitKey> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: AnimatedScale(
        scale: _pressed ? glass.pressedScale : 1.0,
        duration: glass.motionDuration(context, glass.buttonPressDuration),
        curve: Curves.easeOut,
        child: Material(
          color: _hovered
              ? glass.fillFor(LiquidGlassTier.dense)
              : glass.fillFor(LiquidGlassTier.medium),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: glass.glassBorderColor, width: 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _pressed = v),
            child: SizedBox(
              height: 64,
              child: Center(
                child: Text(
                  widget.digit,
                  style: glass.titleStyle(weight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinActionKey extends StatelessWidget {
  const _PinActionKey({
    required this.label,
    required this.icon,
    required this.onTap,
    this.onLongPress,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return Tooltip(
      message: label,
      child: Material(
        color: glass.fillFor(LiquidGlassTier.thin),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: glass.glassBorderColor, width: 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          onLongPress: onLongPress,
          child: SizedBox(
            height: 64,
            child: Center(
              child: Icon(icon, color: glass.textSecondary, size: 24),
            ),
          ),
        ),
      ),
    );
  }
}

class _PinSubmitKey extends StatefulWidget {
  const _PinSubmitKey({required this.isSubmitting, required this.onTap});

  final bool isSubmitting;
  final VoidCallback? onTap;

  @override
  State<_PinSubmitKey> createState() => _PinSubmitKeyState();
}

class _PinSubmitKeyState extends State<_PinSubmitKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final glass = LiquidGlassTheme.of(context);
    return AnimatedScale(
      scale: _pressed ? glass.pressedScale : 1.0,
      duration: glass.motionDuration(context, glass.buttonPressDuration),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: glass.primaryGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: glass.powerSaving
              ? null
              : [
                  BoxShadow(
                    color: glass.primaryAccent.withValues(alpha: 0.28),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _pressed = v),
            child: SizedBox(
              height: 64,
              child: Center(
                child: widget.isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.arrow_forward_rounded,
                        size: 28,
                        color: Colors.white,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
