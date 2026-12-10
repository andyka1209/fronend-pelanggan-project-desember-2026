import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../utils/format.dart';
import 'motion.dart';

// Deretan tanggal yang bisa digeser. Terpotong rapi di tepi areanya;
// yang terpilih berwarna biru solid (tanpa bayangan).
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
        clipBehavior: Clip.hardEdge,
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
      semanticLabel: Fmt.dateLong(Fmt.ymd(day)),
      scale: 0.96,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: 62,
        decoration: BoxDecoration(
          color: selected ? AppColors.pool : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.pool : AppColors.line),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(Fmt.dayShort(day), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: sub)),
            const SizedBox(height: 2),
            Text('${day.day}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: fg)),
            const SizedBox(height: 2),
            Text(Fmt.monthShort(day), style: TextStyle(fontSize: 11.5, color: sub)),
          ],
        ),
      ),
    );
  }
}