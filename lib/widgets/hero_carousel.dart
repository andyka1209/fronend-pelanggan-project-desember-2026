import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import 'app_widgets.dart';

// Kartu foto besar di Beranda. Foto berganti otomatis tiap 5 detik
// (crossfade + zoom pelan). Tanpa foto -> gradasi biru + riak air.
class HeroCarousel extends StatefulWidget {
  final List<String> images;
  final Widget overlay; // isi di atas foto (teks, search bar, chip)
  final double height;
  const HeroCarousel({super.key, required this.images, required this.overlay, this.height = 300});

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(HeroCarousel old) {
    super.didUpdateWidget(old);
    if (old.images.length != widget.images.length) {
      _i = 0;
      _start();
    }
  }

  void _start() {
    _timer?.cancel();
    if (widget.images.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() => _i = (_i + 1) % widget.images.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    final url = images.isEmpty ? null : images[_i % images.length];

    return Column(
      children: [
        Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: AppColors.softShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 1000),
                  child: _Slide(key: ValueKey(url ?? 'fallback'), url: url),
                ),
                // Bayangan tipis atas & bawah supaya teks putih tetap terbaca.
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x330A2540), Color(0x00000000), Color(0x660A2540)],
                      stops: [0, 0.45, 1],
                    ),
                  ),
                ),
                widget.overlay,
                // Indikator geser di bawah ikon kolam (kanan atas). Bawah kartu
                // sudah terisi baris chip, jadi tidak ada ruang di sana.
                if (images.length > 1)
                  Positioned(
                    right: 22,
                    top: 74,
                    child: Row(
                      children: [
                        for (var i = 0; i < images.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            margin: const EdgeInsets.only(left: 4),
                            width: i == _i % images.length ? 16 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: i == _i % images.length ? 0.95 : 0.4),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Slide extends StatelessWidget {
  final String? url;
  const _Slide({super.key, required this.url});

  Widget _fallback() => Container(
        decoration: const BoxDecoration(gradient: AppColors.hero),
        child: const Stack(children: [Positioned.fill(child: Ripples())]),
      );

  @override
  Widget build(BuildContext context) {
    if (url == null) return _fallback();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1.0, end: 1.1),
      duration: const Duration(seconds: 7),
      builder: (_, v, child) => Transform.scale(scale: v, child: child),
      child: Image.network(
        url!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: 700,
        errorBuilder: (_, __, ___) => _fallback(),
        loadingBuilder: (_, child, progress) => progress == null ? child : _fallback(),
      ),
    );
  }
}