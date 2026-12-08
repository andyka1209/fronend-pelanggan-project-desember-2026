import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import 'motion.dart';

// Bar atas halaman biasa: tombol kembali bulat + judul (+ aksi opsional).
class PageTopBar extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const PageTopBar({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 12, 4),
      child: Row(
        children: [
          Pressable(
            scale: 0.9,
            semanticLabel: 'Kembali',
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: AppColors.softShadow,
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: AppColors.ink),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(title,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}