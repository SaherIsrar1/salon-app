import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// A small round button with an icon (back arrow, bell, chat...).
class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color iconColor;
  final Color background;
  final double size;

  /// A small number shown on the corner (e.g. unread messages). Hidden when 0.
  final int badge;

  const RoundIconButton({
    this.badge = 0,
    super.key,
    required this.icon,
    this.onTap,
    this.iconColor = AppColors.charcoal,
    this.background = AppColors.softNeutral,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: background,
      shape: CircleBorder(side: BorderSide(color: background == AppColors.white ? Colors.transparent : AppColors.border)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: size * 0.5, color: iconColor),
        ),
      ),
    );
    if (badge <= 0) return button;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        button,
        Positioned(
          top: -4,
          right: -4,
          child: Container(
            constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.rose,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Text(badge > 99 ? '99+' : '$badge',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}
