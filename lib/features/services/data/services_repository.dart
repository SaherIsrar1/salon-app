import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../models/salon_service.dart';

/// All talking to Supabase for services lives here, so screens never touch the database.
/// Row Level Security decides what each person gets back: customers receive only
/// active services, the owner receives all of them.
class ServicesRepository {
  static const _bucket = 'salon-media';

  Future<List<SalonService>> getAll() async {
    final rows = await supabase.from('services').select().order('sort_order', ascending: true).order('name', ascending: true);
    return rows.map(SalonService.fromMap).toList();
  }

  Future<SalonService> insert(SalonService s) async {
    final row = await supabase.from('services').insert(s.toMap()).select().single();
    return SalonService.fromMap(row);
  }

  Future<void> update(SalonService s) async {
    await supabase.from('services').update(s.toMap()).eq('id', s.id);
  }

  Future<void> setPhotoPath(String id, String path) async {
    await supabase.from('services').update({'photo_path': path}).eq('id', id);
  }

  Future<void> delete(String id) async {
    await supabase.from('services').delete().eq('id', id);
  }

  /// Uploads a photo and returns its path. A new file name each time avoids stale caches.
  Future<String> uploadPhoto(String serviceId, Uint8List bytes, String extension, String mimeType) async {
    final path = 'services/$serviceId-${DateTime.now().millisecondsSinceEpoch}.$extension';
    await supabase.storage.from(_bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType), // a new file name each time, so no overwrite is needed
        );
    return path;
  }

  Future<void> deletePhoto(String path) async {
    await supabase.storage.from(_bucket).remove([path]);
  }
}
