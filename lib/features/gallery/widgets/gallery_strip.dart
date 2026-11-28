import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/photo_placeholder.dart';
import '../../../core/widgets/section_header.dart';
import '../viewmodels/gallery_view_model.dart';

/// Home section: a scrolling row of salon photos; tap one to view it full screen.
/// Hidden until the owner has uploaded at least one photo.
class GalleryStrip extends StatelessWidget {
  const GalleryStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final images = context.watch<GalleryViewModel>().images;
    if (images.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Our gallery'),
        const SizedBox(height: 12),
        SizedBox(
          height: 130,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => GalleryViewer(startIndex: i)),
              ),
              child: PhotoPlaceholder(width: 130, height: 130, radius: 16, seed: i, imageUrl: images[i].url),
            ),
          ),
        ),
      ],
    );
  }
}

/// Full-screen, swipeable photo viewer.
class GalleryViewer extends StatelessWidget {
  final int startIndex;
  const GalleryViewer({super.key, required this.startIndex});

  @override
  Widget build(BuildContext context) {
    final images = context.watch<GalleryViewModel>().images;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Gallery', style: TextStyle(color: Colors.white)),
      ),
      body: PageView.builder(
        controller: PageController(initialPage: startIndex),
        itemCount: images.length,
        itemBuilder: (context, i) => Column(
          children: [
            Expanded(
              child: InteractiveViewer(
                child: Image.network(
                  images[i].url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Center(child: Icon(Icons.broken_image, color: Colors.white54, size: 48)),
                ),
              ),
            ),
            if (images[i].caption.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(images[i].caption, style: const TextStyle(color: Colors.white)),
              ),
          ],
        ),
      ),
    );
  }
}
