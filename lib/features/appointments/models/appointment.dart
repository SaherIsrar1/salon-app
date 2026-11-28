import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

/// Every status an appointment can have (matches the `appointment_status` type in the database).
enum AppointmentStatus {
  pending('pending', 'Pending', AppColors.warning),
  confirmed('confirmed', 'Confirmed', AppColors.success),
  rejected('rejected', 'Rejected', AppColors.danger),
  cancellationRequested('cancellation_requested', 'Cancellation requested', AppColors.danger),
  cancelled('cancelled', 'Cancelled', AppColors.danger),
  rescheduleRequested('reschedule_requested', 'Reschedule requested', AppColors.warning),
  completed('completed', 'Completed', AppColors.rose),
  noShow('no_show', 'No-show', AppColors.muted);

  final String dbValue; // exactly what is stored in the database
  final String label;
  final Color color;
  const AppointmentStatus(this.dbValue, this.label, this.color);

  static AppointmentStatus fromDb(String value) =>
      AppointmentStatus.values.firstWhere((s) => s.dbValue == value, orElse: () => AppointmentStatus.pending);
}

/// One service line of an appointment. It is a SNAPSHOT: the name, price and duration the
/// customer was quoted, so later edits to a service never change old bookings.
class AppointmentService {
  final String name;
  final int price;
  final int durationMinutes;

  const AppointmentService({required this.name, required this.price, required this.durationMinutes});

  factory AppointmentService.fromMap(Map<String, dynamic> m) => AppointmentService(
        name: m['service_name'] as String,
        price: m['price'] as int,
        durationMinutes: m['duration_minutes'] as int,
      );
}

/// "14:30" or "14:30:00" -> "02:30 PM"
String displayTime(String time24) {
  final parts = time24.split(':');
  final h = int.tryParse(parts[0]) ?? 0;
  final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return DateFormat('hh:mm a').format(DateTime(2000, 1, 1, h, m));
}

/// "14:30" -> 870 (minutes since midnight)
int minutesOfDay(String time24) {
  final parts = time24.split(':');
  return (int.tryParse(parts[0]) ?? 0) * 60 + (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0);
}

/// A customer's appointment request / booking (a row of the `appointments` table).
class Appointment {
  final String id;
  final String reference; // "MS-1000"
  final String customerId;
  final String customerName;
  final String customerPhone;
  final DateTime date; // date only
  final String startTime; // 24-hour "HH:mm"
  final AppointmentStatus status;
  final List<AppointmentService> services;
  final int totalPrice;
  final int totalMinutes;
  final DateTime? requestedDate; // customer's proposed new date (reschedule)
  final String? requestedTime;
  final bool isPaid; // cash received (only the owner can set it)
  final String? staffId; // the staff member assigned by the owner (internal; customers never choose)
  final String? staffName;
  final String? offerTitle; // the deal this booking used, if any
  final int discount; // PKR saved by the deal (already taken off totalPrice)

  const Appointment({
    required this.id,
    required this.reference,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.date,
    required this.startTime,
    required this.status,
    required this.services,
    required this.totalPrice,
    required this.totalMinutes,
    this.requestedDate,
    this.requestedTime,
    this.isPaid = false,
    this.staffId,
    this.staffName,
    this.offerTitle,
    this.discount = 0,
  });

  /// Reads one row from `select('*, appointment_services(*)')`.
  factory Appointment.fromMap(Map<String, dynamic> m) {
    String hhmm(String t) => t.length >= 5 ? t.substring(0, 5) : t;
    return Appointment(
      id: m['id'] as String,
      reference: m['reference'] as String,
      customerId: m['customer_id'] as String,
      customerName: m['customer_name'] as String,
      customerPhone: (m['customer_phone'] as String?) ?? '',
      date: DateTime.parse(m['appointment_date'] as String),
      startTime: hhmm(m['start_time'] as String),
      status: AppointmentStatus.fromDb(m['status'] as String),
      services: ((m['appointment_services'] as List?) ?? const [])
          .map((e) => AppointmentService.fromMap(e as Map<String, dynamic>))
          .toList(),
      totalPrice: m['total_price'] as int,
      totalMinutes: m['total_minutes'] as int,
      requestedDate: m['requested_date'] == null ? null : DateTime.parse(m['requested_date'] as String),
      requestedTime: m['requested_time'] == null ? null : hhmm(m['requested_time'] as String),
      isPaid: (m['is_paid'] as bool?) ?? false,
      staffId: m['staff_id'] as String?,
      staffName: (m['staff_members'] as Map<String, dynamic>?)?['name'] as String?,
      offerTitle: m['offer_title'] as String?,
      discount: (m['discount'] as int?) ?? 0,
    );
  }

  String get time => displayTime(startTime);
  String get servicesSummary => services.map((s) => s.name).join(' + ');

  /// True if this appointment and [other] share a day and their times overlap.
  bool overlaps(Appointment other) {
    if (date.year != other.date.year || date.month != other.date.month || date.day != other.date.day) {
      return false;
    }
    final start = minutesOfDay(startTime);
    final end = start + totalMinutes;
    final oStart = minutesOfDay(other.startTime);
    final oEnd = oStart + other.totalMinutes;
    return start < oEnd && oStart < end;
  }
}
