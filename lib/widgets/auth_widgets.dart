import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import 'app_widgets.dart';

// Logo bulat di header. Dibungkus Hero di login & daftar supaya berpindah mulus.
class BrandLogo extends StatelessWidget {
  final double size;
  const BrandLogo({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Icon(Icons.pool_rounded, color: Colors.white, size: size * 0.5),
    );
  }
}

// Header gradasi biru dengan dua gelombang air yang bergerak sangat pelan.
// Gelombang depan berwarna sama dengan latar halaman, jadi header "mengalir"
// ke area form di bawahnya.
class WaveHeader extends StatefulWidget {
  final double height;
  final Widget child;
  const WaveHeader({super.key, required this.height, required this.child});

  @override
  State<WaveHeader> createState() => _WaveHeaderState();
}

class _WaveHeaderState extends State<WaveHeader> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(decoration: BoxDecoration(gradient: AppColors.hero)),
          ),
          const Positioned.fill(child: Ripples()),
          Positioned(
            left: 0,
            right: 0,
            bottom: -1,
            height: 64,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, __) => CustomPaint(painter: _WavePainter(_c.value)),
            ),
          ),
          Positioned.fill(child: widget.child),
        ],
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final double t; // 0..1, satu siklus penuh = loop mulus tanpa patahan
  _WavePainter(this.t);

  Path _wave(Size s, {required double base, required double amp, required double freq, required double dir, required double phase}) {
    final p = Path()..moveTo(0, s.height);
    for (double x = 0; x <= s.width; x += 6) {
      final y = base + math.sin((x / s.width) * 2 * math.pi * freq + dir * t * 2 * math.pi + phase) * amp;
      p.lineTo(x, y);
    }
    return p
      ..lineTo(s.width, s.height)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _wave(size, base: size.height * 0.42, amp: 7, freq: 1.2, dir: -1, phase: 1.5),
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
    canvas.drawPath(
      _wave(size, base: size.height * 0.62, amp: 6, freq: 1.0, dir: 1, phase: 0),
      Paint()..color = AppColors.mist,
    );
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.t != t;
}

// Field isian: glow biru tipis + ikon berubah warna saat difokuskan.
class AuthField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool password;
  final TextInputType? keyboardType;
  final TextInputAction? action;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;

  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.password = false,
    this.keyboardType,
    this.action,
    this.validator,
    this.onSubmitted,
    this.autofillHints,
  });

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  final _focus = FocusNode();
  bool _focused = false;
  bool _hide = true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() => _focused = _focus.hasFocus);
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: AppColors.pool.withValues(alpha: 0.16),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : const [],
      ),
      child: TextFormField(
        focusNode: _focus,
        controller: widget.controller,
        obscureText: widget.password && _hide,
        keyboardType: widget.keyboardType,
        textInputAction: widget.action,
        validator: widget.validator,
        onFieldSubmitted: widget.onSubmitted,
        autofillHints: widget.autofillHints,
        decoration: InputDecoration(
          labelText: widget.label,
          prefixIcon: TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: _focused ? AppColors.pool : AppColors.textSecondary),
            duration: const Duration(milliseconds: 220),
            builder: (_, color, __) => Icon(widget.icon, size: 20, color: color),
          ),
          suffixIcon: widget.password
              ? IconButton(
                  onPressed: () => setState(() => _hide = !_hide),
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      _hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      key: ValueKey(_hide),
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

// Banner error yang turun/naik dengan halus. message null = tersembunyi.
class AuthError extends StatelessWidget {
  final String? message;
  const AuthError(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: message == null
            ? const SizedBox(key: ValueKey('none'), width: double.infinity)
            : Padding(
                key: ValueKey(message),
                padding: const EdgeInsets.only(bottom: 16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.danger),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          message!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}