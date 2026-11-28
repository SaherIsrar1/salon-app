import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/photo_picker.dart';
import '../models/gallery_image.dart';

/// Salon photo gallery: everyone can look, only the owner can add or delete photos.
class GalleryViewModel extends ChangeNotifier {
  static const _bucket = 'salon-media';

  List<GalleryImage> _images = [];
  bool _isLoading = false;
  String? _error;
  String? _userKey = '__none__';

  List<GalleryImage> get images => _images;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void bindUser(String? userId) {
    if (userId == _userKey) return;
    _userKey = userId;
    Future.microtask(load);
  }

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final rows = await supabase.from('gallery_images').select().order('sort_order', ascending: true).order('created_at', ascending: false);
      _images = rows.map(GalleryImage.fromMap).toList();
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Owner: upload a photo and add it to the gallery. Returns an error message or null.
  Future<String?> add(PickedPhoto photo, {String caption = ''}) async {
    try {
      final path = 'gallery/${DateTime.now().millisecondsSinceEpoch}.${photo.extension}';
      await supabase.storage.from(_bucket).uploadBinary(
            path,
            photo.bytes,
            fileOptions: FileOptions(contentType: photo.mimeType),
          );
      await supabase.from('gallery_images').insert({'photo_path': path, 'caption': caption});
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> remove(GalleryImage image) async {
    try {
      await supabase.from('gallery_images').delete().eq('id', image.id);
      try {
        await supabase.storage.from(_bucket).remove([image.photoPath]);
      } catch (_) {/* the row is gone; a leftover file is harmless */}
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }
}
