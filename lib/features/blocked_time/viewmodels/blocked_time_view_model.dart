import 'package:flutter/foundation.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';

/// A holiday, break or other period when the salon takes no bookings
/// (a row of `blocked_slots`; no times = the whole day).
class BlockedSlot {
  final String id;
  final DateTime date;
  final String? startTime; // "HH:mm"
  final String? endTime;
  final String reason;

  const BlockedSlot({required this.id, required this.date, this.startTime, this.endTime, required this.reason});

  bool get isAllDay => startTime == null;

  factory BlockedSlot.fromMap(Map<String, dynamic> m) {
    String? hhmm(String? t) => t?.substring(0, 5);
    return BlockedSlot(
      id: m['id'] as String,
      date: DateTime.parse(m['blocked_date'] as String),
      startTime: hhmm(m['start_time'] as String?),
      endTime: hhmm(m['end_time'] as String?),
      reason: (m['reason'] as String?) ?? '',
    );
  }
}

/// Owner: block days or hours so customers cannot book them (holidays, breaks, special hours).
class BlockedTimeViewModel extends ChangeNotifier {
  List<BlockedSlot> _slots = [];
  bool _isLoading = false;
  String? _error;
  String? _userKey = '__none__';

  List<BlockedSlot> get slots => _slots;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void bindUser(String? userId, {required bool isOwner}) {
    final key = isOwner ? userId : null;
    if (key == _userKey) return;
    _userKey = key;
    Future.microtask(() {
      _slots = [];
      notifyListeners();
      if (key != null) load();
    });
  }

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final rows = await supabase.from('blocked_slots').select().order('blocked_date', ascending: true).order('start_time', ascending: true);
      _slots = rows.map(BlockedSlot.fromMap).toList();
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Returns an error message, or null when it worked.
  Future<String?> add(DateTime date, {String? start, String? end, String reason = ''}) async {
    try {
      await supabase.from('blocked_slots').insert({
        'blocked_date': _date(date),
        'start_time': start,
        'end_time': end,
        'reason': reason.trim().isEmpty ? null : reason.trim(),
      });
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> remove(String id) async {
    try {
      await supabase.from('blocked_slots').delete().eq('id', id);
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }
}
