import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The Moments Salon logo (vector, from assets/brand/moments-logo.svg).
/// Only the size may change. Never recolor, crop or restyle the logo.
class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 88});

  static const assetPath = 'assets/brand/moments-logo.svg';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      assetPath,
      width: size,
      height: size,
      semanticsLabel: 'Moments Salon logo',
    );
  }
}
