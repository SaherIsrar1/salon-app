import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';
import '../data/appointments_repository.dart';
import '../models/appointment.dart';

/// The list of appointments, used by both the customer and the owner screens.
/// The database only sends each person what they may see, and Supabase Realtime tells us
/// when something changes so the screens refresh by themselves.
class AppointmentsViewModel extends ChangeNotifier {
  AppointmentsViewModel({AppointmentsRepository? repository}) : _repo = repository ?? AppointmentsRepository();

  final AppointmentsRepository _repo;
  List<Appointment> _items = [];
  bool _isLoading = false;
  String? _error;
  String? _userId;
  RealtimeChannel? _channel;

  AppointmentsRepository get repository => _repo;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Appointment> get all => List.unmodifiable(_items);

  /// Called by the app whenever the signed-in person changes.
  void bindUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    Future.microtask(() {
      _unsubscribe();
      _items = [];
      notifyListeners();
      if (userId != null) {
        load();
        _subscribe(userId);
      }
    });
  }

  /// Customer view: not finished yet.
  List<Appointment> get upcoming => _items
      .where((a) =>
          a.status != AppointmentStatus.completed &&
          a.status != AppointmentStatus.cancelled &&
          a.status != AppointmentStatus.rejected &&
          a.status != AppointmentStatus.noShow)
      .toList();

  /// Customer view: finished, cancelled or rejected.
  List<Appointment> get past => _items.where((a) => !upcoming.contains(a)).toList().reversed.toList();

  /// Owner view: requests waiting for a decision.
  List<Appointment> get pendingRequests => _items.where((a) => a.status == AppointmentStatus.pending).toList();

  List<Appointment> onDate(DateTime d) =>
      _items.where((a) => a.date.year == d.year && a.date.month == d.month && a.date.day == d.day).toList();

  Appointment? byId(String id) {
    for (final a in _items) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// A hint for the owner screen. The database re-checks this when the owner approves.
  bool hasConflict(Appointment a) =>
      _items.any((o) => o.id != a.id && o.status == AppointmentStatus.confirmed && a.overlaps(o));

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }
    try {
      _items = await _repo.fetchAll();
      _error = null;
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  // ---- actions: each returns an error message, or null when it worked ----

  Future<String?> setStatus(String id, AppointmentStatus status, {String? note, bool applyRequested = true}) =>
      _run(() => _repo.setStatus(id, status, note: note, applyRequested: applyRequested));

  Future<String?> markPaid(String id) => _run(() => _repo.markPaid(id));

  Future<String?> assignStaff(String appointmentId, String? staffId) =>
      _run(() => _repo.assignStaff(appointmentId, staffId));

  Future<String?> staffSetStatus(String id, AppointmentStatus status) =>
      _run(() => _repo.staffSetStatus(id, status));

  Future<String?> requestCancellation(String id) => _run(() => _repo.requestCancellation(id));

  Future<String?> requestReschedule(String id, DateTime date, String time24) =>
      _run(() => _repo.requestReschedule(id, date, time24));

  Future<String?> _run(Future<void> Function() action) async {
    try {
      await action();
      await load(silent: true);
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  // ---- realtime ----
  void _subscribe(String userId) {
    _channel = supabase
        .channel('appointments-$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'appointments',
          callback: (_) => load(silent: true),
        )
        .subscribe();
  }

  void _unsubscribe() {
    final c = _channel;
    _channel = null;
    if (c != null) supabase.removeChannel(c);
  }

  @override
  void dispose() {
    _unsubscribe();
    super.dispose();
  }
}
