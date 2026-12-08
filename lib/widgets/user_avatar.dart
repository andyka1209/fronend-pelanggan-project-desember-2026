// lib/widgets/user_avatar.dart
import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/app_user.dart';
import '../utils/cloudinary.dart';

// Foto profil bulat. Ada foto -> Image.network (dioptimasi Cloudinary);
// belum ada/gagal dimuat -> gradasi biru + inisial nama.
class UserAvatar extends StatelessWidget {
  final AppUser? user;
  final double size;
  final double borderWidth;

  const UserAvatar({
    super.key,
    required this.user,
    this.size = 46,
    this.borderWidth = 2.5,
  });

  @override
  Widget build(BuildContext context) {
    final initial = user?.initial ?? 'P';
    final url = user?.avatarUrl;
    final side = size * 0.42;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.hero,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: borderWidth),
        boxShadow: AppColors.softShadow,
      ),
      child: ClipOval(
        child: url == null || url.isEmpty
            ? _initial(initial, side)
            : Image.network(
                cld(url, w: size.toInt() * 3, h: size.toInt() * 3),
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _initial(initial, side),
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : _initial(initial, side),
              ),
      ),
    );
  }

  Widget _initial(String initial, double fontSize) => Center(
    child: Text(
      initial,
      style: TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w800,
        fontSize: fontSize,
      ),
    ),
  );
}
