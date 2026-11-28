import '../../../core/config/supabase_client.dart';

/// One salon photo (a row of the `gallery_images` table; the file is in the `salon-media` bucket).
class GalleryImage {
  final String id;
  final String photoPath;
  final String caption;

  const GalleryImage({required this.id, required this.photoPath, required this.caption});

  factory GalleryImage.fromMap(Map<String, dynamic> m) => GalleryImage(
        id: m['id'] as String,
        photoPath: m['photo_path'] as String,
        caption: (m['caption'] as String?) ?? '',
      );

  String get url => supabase.storage.from('salon-media').getPublicUrl(photoPath);
}
