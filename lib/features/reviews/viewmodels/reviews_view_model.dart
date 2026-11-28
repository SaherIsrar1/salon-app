import 'package:flutter/foundation.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';

/// Reviews: the salon's overall rating, and which of MY appointments I already reviewed.
/// The database only allows a review for your own COMPLETED appointment, once.
class ReviewsViewModel extends ChangeNotifier {
  final Set<String> _reviewed = {};
  double _average = 0;
  int _count = 0;
  String? _userKey = '__none__';

  double get average => _average;
  int get count => _count;
  bool hasReviewed(String appointmentId) => _reviewed.contains(appointmentId);

  void bindUser(String? userId) {
    if (userId == _userKey) return;
    _userKey = userId;
    Future.microtask(() {
      _reviewed.clear();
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
      final mine = await supabase.from('reviews').select('appointment_id');
      _reviewed
        ..clear()
        ..addAll(mine.map((r) => r['appointment_id'] as String));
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

  /// Returns an error message, or null when the review was saved.
  Future<String?> submit(String appointmentId, int rating, String comment) async {
    try {
      await supabase.from('reviews').insert({
        'appointment_id': appointmentId,
        'customer_id': supabase.auth.currentUser!.id,
        'rating': rating,
        'comment': comment.trim(),
      });
      await load();
      return null;
    } catch (e) {
      final text = friendlyError(e);
      return text.contains('duplicate') ? 'You already reviewed this appointment.' : text;
    }
  }
}
