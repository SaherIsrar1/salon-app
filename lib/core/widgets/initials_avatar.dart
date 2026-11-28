import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Round avatar showing a person's initials, e.g. "Ayesha Khan" -> "AK".
class InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool filled;

  const InitialsAvatar({super.key, required this.name, this.size = 44, this.filled = false});

  String get _initials {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? AppColors.rose : AppColors.paleRose,
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontSize: size * 0.36,
              fontWeight: FontWeight.w600,
              color: filled ? Colors.white : AppColors.deepRose,
            ),
      ),
    );
  }
}
