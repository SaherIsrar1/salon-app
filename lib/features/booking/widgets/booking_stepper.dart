import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// "Services > Date & time > Review" progress indicator. [step] is 1, 2 or 3.
class BookingStepper extends StatelessWidget {
  final int step;
  const BookingStepper({super.key, required this.step});

  static const _labels = ['Services', 'Date & time', 'Review'];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final children = <Widget>[];
    for (var i = 0; i < _labels.length; i++) {
      final number = i + 1;
      final done = number < step;
      final active = number == step;
      children.add(
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (done || active) ? AppColors.rose : AppColors.softNeutral,
            border: (done || active) ? null : Border.all(color: AppColors.border),
          ),
          child: done
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : Text(
                  '$number',
                  style: text.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : AppColors.muted,
                  ),
                ),
        ),
      );
      children.add(const SizedBox(width: 6));
      children.add(
        Text(
          _labels[i],
          style: text.labelSmall?.copyWith(
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
            color: active ? AppColors.deepRose : AppColors.muted,
          ),
        ),
      );
      if (i < _labels.length - 1) {
        children.add(
          Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              color: done ? AppColors.rose : AppColors.border,
            ),
          ),
        );
      }
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Row(children: children),
    );
  }
}
