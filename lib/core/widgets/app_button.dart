import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

enum AppButtonKind { primary, secondary, danger, success }

/// One button used everywhere, so every screen looks the same.
///  - primary:   filled rose (main action)
///  - secondary: white with a rose outline
///  - danger:    white with a red outline (cancel / reject)
///  - success:   filled green (approve)
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonKind kind;
  final IconData? icon;
  final bool small;
  final bool loading;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = AppButtonKind.primary,
    this.icon,
    this.small = false,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final height = small ? 40.0 : 50.0;
    final radius = BorderRadius.circular(small ? 12 : 14);
    final textStyle = Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: small ? 12.5 : 14,
        );

    final Widget content = loading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: small ? 16 : 18), const SizedBox(width: 6)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    final action = loading ? null : onPressed;
    final padding = EdgeInsets.symmetric(horizontal: small ? 10 : 20);

    switch (kind) {
      case AppButtonKind.primary:
      case AppButtonKind.success:
        return FilledButton(
          onPressed: action,
          style: FilledButton.styleFrom(
            backgroundColor: kind == AppButtonKind.success ? AppColors.success : AppColors.rose,
            minimumSize: Size(small ? 0 : double.infinity, height),
            padding: padding,
            shape: RoundedRectangleBorder(borderRadius: radius),
            textStyle: textStyle,
          ),
          child: content,
        );
      case AppButtonKind.secondary:
      case AppButtonKind.danger:
        final color = kind == AppButtonKind.danger ? AppColors.danger : AppColors.rose;
        return OutlinedButton(
          onPressed: action,
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color),
            minimumSize: Size(small ? 0 : double.infinity, height),
            padding: padding,
            shape: RoundedRectangleBorder(borderRadius: radius),
            textStyle: textStyle,
          ),
          child: content,
        );
    }
  }
}
