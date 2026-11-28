import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// A section title with an optional "See all" link on the right.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(title, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        ),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              actionLabel!,
              style: text.bodySmall?.copyWith(
                color: AppColors.rose,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }
}
