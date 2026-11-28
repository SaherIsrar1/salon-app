import '../../../core/config/supabase_client.dart';
import '../models/appointment.dart';

/// One time slot for a day, as decided by the database (`available_slots`).
class SlotOption {
  final String time24; // "HH:mm"
  final bool isAvailable;
  const SlotOption(this.time24, this.isAvailable);
  String get label => displayTime(time24);
}

/// Every change to an appointment goes through a checked database function (RPC), so rules
/// such as conflicts, cancellation windows and prices are enforced on the server.
class AppointmentsRepository {
  static const _select = '*, appointment_services(*), staff_members(name)';

  /// A customer receives only their own appointments; the owner receives all.
  Future<List<Appointment>> fetchAll() async {
    final rows = await supabase
        .from('appointments')
        .select(_select)
        .order('appointment_date', ascending: true)
        .order('start_time', ascending: true);
    return rows.map(Appointment.fromMap).toList();
  }

  Future<Appointment> fetchOne(String id) async {
    final row = await supabase.from('appointments').select(_select).eq('id', id).single();
    return Appointment.fromMap(row);
  }

  Future<List<SlotOption>> availableSlots(DateTime date, int minutes, {String? excludeAppointmentId}) async {
    final rows = await supabase.rpc('available_slots', params: {
      'p_date': _dateString(date),
      'p_minutes': minutes,
      'p_exclude': excludeAppointmentId,
    }) as List;
    return rows
        .map((r) => SlotOption((r['slot_time'] as String).substring(0, 5), r['is_available'] as bool))
        .toList();
  }

  Future<String> createAppointment(DateTime date, String time24, List<String> serviceIds, {String? offerId}) async {
    final row = await supabase.rpc('create_appointment', params: {
      'p_date': _dateString(date),
      'p_time': time24,
      'p_service_ids': serviceIds,
      'p_offer_id': offerId,
    });
    return (row as Map<String, dynamic>)['id'] as String;
  }

  Future<void> setStatus(String id, AppointmentStatus status, {String? note, bool applyRequested = true}) async {
    await supabase.rpc('set_appointment_status', params: {
      'p_id': id,
      'p_status': status.dbValue,
      'p_note': note,
      'p_apply_requested': applyRequested,
    });
  }

  /// Owner: give an appointment to a staff member (null = unassign).
  Future<void> assignStaff(String appointmentId, String? staffId) async {
    await supabase.rpc('assign_staff', params: {'p_appointment_id': appointmentId, 'p_staff_id': staffId});
  }

  /// Staff: finish an appointment assigned to them (completed or no-show).
  Future<void> staffSetStatus(String id, AppointmentStatus status) async {
    await supabase.rpc('staff_set_status', params: {'p_id': id, 'p_status': status.dbValue});
  }

  Future<void> markPaid(String id) async {
    await supabase.rpc('mark_paid', params: {'p_id': id});
  }

  Future<void> requestCancellation(String id) async {
    await supabase.rpc('request_cancellation', params: {'p_id': id});
  }

  Future<void> requestReschedule(String id, DateTime date, String time24) async {
    await supabase.rpc('request_reschedule', params: {
      'p_id': id,
      'p_date': _dateString(date),
      'p_time': time24,
    });
  }

  String _dateString(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
