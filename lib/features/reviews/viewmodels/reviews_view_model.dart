import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/photo_picker.dart';

/// One review, with the optional photo and the owner's reply.
class SalonReview {
  final String id;
  final String appointmentId;
  final int rating;
  final String comment;
  final String? photoPath;
  final String? ownerReply;
  final DateTime createdAt;
  final String customerName;

  const SalonReview({
    required this.id,
    required this.appointmentId,
    required this.rating,
    required this.comment,
    required this.photoPath,
    required this.ownerReply,
    required this.createdAt,
    this.customerName = '',
  });

  factory SalonReview.fromMap(Map<String, dynamic> m) => SalonReview(
        id: m['id'] as String,
        appointmentId: m['appointment_id'] as String,
        rating: (m['rating'] as num).toInt(),
        comment: (m['comment'] as String?) ?? '',
        photoPath: m['photo_path'] as String?,
        ownerReply: m['owner_reply'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
        customerName: ((m['appointments'] as Map?)?['customer_name'] as String?) ?? '',
      );
}

/// Reviews: the salon's overall rating, which of MY appointments I already reviewed (with the
/// owner's reply), and, for the owner, every review.
/// The database only allows a review for your own COMPLETED appointment, once.
class ReviewsViewModel extends ChangeNotifier {
  final Map<String, SalonReview> _mine = {};
  List<SalonReview> _all = [];
  double _average = 0;
  int _count = 0;
  String? _userKey = '__none__';

  double get average => _average;
  int get count => _count;
  List<SalonReview> get allReviews => _all;
  bool hasReviewed(String appointmentId) => _mine.containsKey(appointmentId);
  SalonReview? reviewFor(String appointmentId) => _mine[appointmentId];

  void bindUser(String? userId) {
    if (userId == _userKey) return;
    _userKey = userId;
    Future.microtask(() {
      _mine.clear();
      _all = [];
      if (userId == null) {
        _average = 0;
        _count = 0;
        notifyListeners();
      } else {
        load();
      }
    });
  }

  Future<void> load() async {
    try {
      final mine = await supabase.from('reviews').select();
      _mine
        ..clear()
        ..addEntries(mine.map((r) {
          final v = SalonReview.fromMap(r);
          return MapEntry(v.appointmentId, v);
        }));
      final stats = await supabase.rpc('review_stats') as List;
      if (stats.isNotEmpty) {
        _average = (stats.first['average_rating'] as num).toDouble();
        _count = (stats.first['review_count'] as num).toInt();
      }
    } catch (_) {
      // Reviews are a bonus: if this fails the rest of the app still works.
    }
    notifyListeners();
  }

  /// Owner: every review, newest first, with the customer's name.
  Future<String?> loadAll() async {
    try {
      final rows = await supabase.from('reviews').select('*, appointments(customer_name)').order('created_at', ascending: false).limit(100);
      _all = rows.map(SalonReview.fromMap).toList();
      notifyListeners();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// Owner: answer a review. Returns an error message, or null.
  Future<String?> reply(SalonReview r, String text) async {
    try {
      await supabase.rpc('reply_to_review', params: {'p_id': r.id, 'p_reply': text.trim()});
      return await loadAll();
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// A short-lived link to a review photo (the bucket is private).
  Future<String> photoUrl(String path) => supabase.storage.from('review-photos').createSignedUrl(path, 3600);

  /// Returns an error message, or null when the review was saved.
  Future<String?> submit(String appointmentId, int rating, String comment, {PickedPhoto? photo}) async {
    try {
      final uid = supabase.auth.currentUser!.id;
      String? photoPath;
      if (photo != null) {
        photoPath = '$uid/${DateTime.now().millisecondsSinceEpoch}.${photo.extension}';
        await supabase.storage.from('review-photos').uploadBinary(photoPath, photo.bytes, fileOptions: FileOptions(contentType: photo.mimeType));
      }
      await supabase.from('reviews').insert({
        'appointment_id': appointmentId,
        'customer_id': uid,
        'rating': rating,
        'comment': comment.trim(),
        'photo_path': photoPath,
      });
      await load();
      return null;
    } catch (e) {
      final text = friendlyError(e);
      return text.contains('duplicate') ? 'You already reviewed this appointment.' : text;
    }
  }
}
