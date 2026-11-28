import 'package:material_ui/material_ui.dart';

/// A salon photo. Shows the uploaded picture when [imageUrl] is given; otherwise (or while it
/// loads / if it fails) a pink gradient box, so layouts never look empty.
class PhotoPlaceholder extends StatelessWidget {
  final double? width;
  final double? height;
  final double radius;
  final int seed;
  final IconData icon;
  final String? imageUrl;

  const PhotoPlaceholder({
    super.key,
    this.width,
    this.height,
    this.radius = 16,
    this.seed = 0,
    this.icon = Icons.auto_awesome_outlined,
    this.imageUrl,
  });

  static const _palettes = [
    [Color(0xFFF3D4E3), Color(0xFFD98BB0)],
    [Color(0xFFF8EAF1), Color(0xFFC9769F)],
    [Color(0xFFEBD3E0), Color(0xFFB85C88)],
    [Color(0xFFFBE4EE), Color(0xFFE0A3C0)],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = _palettes[seed % _palettes.length];
    final fallback = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
      child: Center(child: Icon(icon, color: Colors.white.withValues(alpha: 0.85), size: 34)),
    );
    if (imageUrl == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        imageUrl!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) => progress == null ? child : fallback,
        errorBuilder: (context, error, stack) => fallback,
      ),
    );
  }
}
