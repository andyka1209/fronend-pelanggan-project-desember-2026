import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../utils/format.dart';
import 'motion.dart';

// Deretan tanggal yang bisa digeser; yang terpilih berwarna gradasi biru.
class DayStrip extends StatelessWidget {
  final List<DateTime> days;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelect;
  const DayStrip({super.key, required this.days, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        itemCount: days.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final d = days[i];
          final sel = selected != null && Fmt.ymd(d) == Fmt.ymd(selected!);
          return _DayChip(day: d, selected: sel, onTap: () => onSelect(d));
        },
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  final DateTime day;
  final bool selected;
  final VoidCallback onTap;
  const _DayChip({required this.day, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.ink;
    final sub = selected ? Colors.white.withValues(alpha: 0.85) : AppColors.textSecondary;
    return Pressable(
      onTap: onTap,
      scale: 0.94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: 62,
        decoration: BoxDecoration(
          gradient: selected ? AppColors.action : null,
          color: selected ? null : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: selected ? null : Border.all(color: AppColors.line),
          boxShadow: selected
              ? [BoxShadow(color: AppColors.pool.withValues(alpha: 0.32), blurRadius: 14, offset: const Offset(0, 6))]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(Fmt.dayShort(day), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: sub)),
            const SizedBox(height: 2),
            Text('${day.day}', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: fg)),
            const SizedBox(height: 2),
            Text(Fmt.monthShort(day), style: TextStyle(fontSize: 11.5, color: sub)),
          ],
        ),
      ),
    );
  }
}