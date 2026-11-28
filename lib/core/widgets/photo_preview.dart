import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The photo box on the owner's edit screens. It shows the WHOLE picture (not cropped or zoomed),
/// so what the owner picks is exactly what they see. Tap to choose or change the photo.
class PhotoPreview extends StatelessWidget {
  final Uint8List? bytes; // a freshly picked photo
  final String? url; // the photo already saved
  final String emptyLabel;
  final VoidCallback onTap;
  final double height;

  const PhotoPreview({
    super.key,
    required this.bytes,
    required this.url,
    required this.emptyLabel,
    required this.onTap,
    this.height = 220,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget? image;
    if (bytes != null) {
      image = Image.memory(bytes!, fit: BoxFit.contain);
    } else if (url != null) {
      image = Image.network(
        url!,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : const Center(child: CircularProgressIndicator()),
        errorBuilder: (context, error, stack) => const Icon(Icons.broken_image_outlined, color: AppColors.muted),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: image == null ? AppColors.softNeutral : AppColors.paleRose,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.rose),
        ),
        child: image != null
            ? Center(child: image)
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.upload_outlined, color: AppColors.rose, size: 28),
                  const SizedBox(height: 6),
                  Text(emptyLabel, style: text.labelLarge?.copyWith(color: AppColors.deepRose)),
                  Text('JPG, PNG or WebP · max 5 MB', style: text.labelSmall?.copyWith(color: AppColors.muted)),
                ],
              ),
      ),
    );
  }
}
