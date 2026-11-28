import 'package:flutter/foundation.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';
import '../models/wellness_tip.dart';

/// Beauty & Wellness Corner: tips everyone can read, managed by the owner.
class WellnessViewModel extends ChangeNotifier {
  List<WellnessTip> _tips = [];
  bool _isLoading = false;
  String? _error;
  String? _userKey = '__none__';

  List<WellnessTip> get tips => _tips;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<WellnessTip> inCategory(TipCategory c, {bool onlyActive = true}) =>
      _tips.where((t) => t.category == c && (!onlyActive || t.isActive)).toList();

  /// "Daily tip": one active tip per category that changes every day.
  WellnessTip? tipOfTheDay(TipCategory c) {
    final list = inCategory(c);
    if (list.isEmpty) return null;
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year)).inDays;
    return list[dayOfYear % list.length];
  }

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
      final rows = await supabase.from('wellness_tips').select().order('created_at', ascending: true);
      _tips = rows.map(WellnessTip.fromMap).toList();
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  // ---- owner actions: return an error message or null ----

  Future<String?> save(WellnessTip tip) async {
    try {
      if (tip.id.isEmpty) {
        await supabase.from('wellness_tips').insert(tip.toMap());
      } else {
        await supabase.from('wellness_tips').update(tip.toMap()).eq('id', tip.id);
      }
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> remove(String id) async {
    try {
      await supabase.from('wellness_tips').delete().eq('id', id);
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }
}
