import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import 'app_components.dart';

// Baris "label ........ nilai" untuk struk & ringkasan.
class KvRow extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;
  const KvRow(this.label, this.value, {super.key, this.strong = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: kNumeric.copyWith(
                fontSize: strong ? 17 : 13.5,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                color: strong ? AppColors.pool : AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}