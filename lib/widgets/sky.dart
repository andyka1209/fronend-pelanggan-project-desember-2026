import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';

// Latar langit biru sangat muda, statis. (Awan bergerak dihapus: hiasan tanpa fungsi.)
class SkyBackground extends StatelessWidget {
  final Widget child;
  const SkyBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.page),
      child: child,
    );
  }
}
