import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';
import '../models/leave_request.dart';

/// Leave requests. A staff member sees and manages their own; the owner sees everyone's and decides.
/// Row Level Security makes the database return only the right rows for each person.
class LeaveViewModel extends ChangeNotifier {
  List<LeaveRequest> _all = [];
  bool _isLoading = false;
  String? _error;
  String? _userKey = '__none__';
  RealtimeChannel? _channel;

  List<LeaveRequest> get all => _all;
  List<LeaveRequest> get pending => _all.where((l) => l.status == LeaveStatus.pending).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Staff and owner use leave; customers never load it.
  void bindUser(String? userId, {required bool isOwner, required bool isStaff}) {
    final key = (isOwner || isStaff) ? userId : null;
    if (key == _userKey) return;
    _userKey = key;
    Future.microtask(() {
      _channel?.unsubscribe();
      _channel = null;
      _all = [];
      notifyListeners();
      if (key != null) {
        load();
        _channel = supabase
            .channel('leave-$key')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: 'leave_requests',
              callback: (_) => load(silent: true),
            )
            .subscribe();
      }
    });
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      notifyListeners();
    }
    try {
      final rows = await supabase
          .from('leave_requests')
          .select('*, staff_members(name)')
          .order('start_date', ascending: false);
      _all = rows.map(LeaveRequest.fromMap).toList();
      _error = null;
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  // Each action returns an error message, or null when it worked.

  Future<String?> request(DateTime start, DateTime end, String reason) =>
      _run(() => supabase.rpc('request_leave', params: {
            'p_start': _day(start),
            'p_end': _day(end),
            'p_reason': reason.trim(),
          }));

  Future<String?> cancel(String id) => _run(() => supabase.rpc('cancel_leave', params: {'p_id': id}));

  Future<String?> decide(String id, {required bool approve, String note = ''}) =>
      _run(() => supabase.rpc('decide_leave', params: {'p_id': id, 'p_approve': approve, 'p_note': note.trim()}));

  Future<String?> _run(Future<dynamic> Function() action) async {
    try {
      await action();
      await load(silent: true);
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  String _day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }
}
