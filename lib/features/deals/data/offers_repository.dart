import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/photo_picker.dart';
import '../models/offer.dart';

/// Offers from Supabase. Customers only receive live offers (active and inside their dates);
/// the owner receives all of them. Row Level Security does that filtering.
class OffersRepository {
  static const _bucket = 'salon-media';

  Future<List<Offer>> getAll() async {
    final rows = await supabase.from('offers').select().order('created_at', ascending: false);
    return rows.map(Offer.fromMap).toList();
  }

  Future<Offer> insert(Offer offer) async {
    final row = await supabase.from('offers').insert(offer.toMap()).select().single();
    return Offer.fromMap(row);
  }

  Future<void> update(Offer offer) async {
    await supabase.from('offers').update(offer.toMap()).eq('id', offer.id);
  }

  Future<void> delete(String id) async {
    await supabase.from('offers').delete().eq('id', id);
  }

  Future<String> uploadPhoto(String offerId, PickedPhoto photo) async {
    final path = 'offers/$offerId-${DateTime.now().millisecondsSinceEpoch}.${photo.extension}';
    await supabase.storage.from(_bucket).uploadBinary(
          path,
          photo.bytes,
          fileOptions: FileOptions(contentType: photo.mimeType),
        );
    await supabase.from('offers').update({'photo_path': path}).eq('id', offerId);
    return path;
  }

  Future<void> deletePhoto(String path) async {
    await supabase.storage.from(_bucket).remove([path]);
  }
}
