import 'package:flutter_test/flutter_test.dart';

import 'package:moments_salon/features/appointments/models/appointment.dart';
import 'package:moments_salon/features/booking/viewmodels/booking_view_model.dart';
import 'package:moments_salon/features/services/models/salon_service.dart';

SalonService _service(String id, int minutes, int price) => SalonService(
      id: id,
      name: 'Service $id',
      description: '',
      category: 'Hair',
      durationMinutes: minutes,
      price: price,
    );

Map<String, dynamic> _row({
  required String id,
  required String time,
  required int minutes,
  String status = 'pending',
  String date = '2026-12-01',
}) =>
    {
      'id': id,
      'reference': 'MS-1000',
      'customer_id': 'c1',
      'customer_name': 'Test',
      'customer_phone': '0300',
      'appointment_date': date,
      'start_time': time,
      'status': status,
      'total_price': 4300,
      'total_minutes': minutes,
      'requested_date': null,
      'requested_time': null,
      'is_paid': false,
      'appointment_services': [
        {'service_name': 'Haircut & Styling', 'price': 1500, 'duration_minutes': 45},
        {'service_name': 'Facial Glow', 'price': 2800, 'duration_minutes': 60},
      ],
    };

void main() {
  group('BookingViewModel (what the customer sees before submitting)', () {
    test('adds up price and duration of several services', () {
      final booking = BookingViewModel()
        ..toggleService(_service('a', 45, 1500))
        ..toggleService(_service('b', 60, 2800));
      expect(booking.totalPrice, 4300);
      expect(booking.totalMinutes, 105);
    });

    test('removing a service updates the totals', () {
      final a = _service('a', 45, 1500);
      final booking = BookingViewModel()
        ..toggleService(a)
        ..toggleService(_service('b', 60, 2800))
        ..toggleService(a);
      expect(booking.totalPrice, 2800);
      expect(booking.isSelected('a'), isFalse);
    });

    test('a time that is not offered by the database cannot be selected', () {
      final booking = BookingViewModel()..selectTime('10:30');
      expect(booking.selectedTime, isNull);
    });
  });

  group('Appointment (read from a database row)', () {
    test('parses a row with its service snapshot lines', () {
      final a = Appointment.fromMap(_row(id: 'x', time: '11:30:00', minutes: 105, status: 'cancellation_requested'));
      expect(a.status, AppointmentStatus.cancellationRequested);
      expect(a.startTime, '11:30');
      expect(a.time, '11:30 AM');
      expect(a.services.length, 2);
      expect(a.servicesSummary, 'Haircut & Styling + Facial Glow');
      expect(a.totalPrice, 4300);
    });

    test('detects overlapping times on the same day', () {
      final a = Appointment.fromMap(_row(id: 'a', time: '11:30:00', minutes: 105)); // 11:30 - 13:15
      final overlapping = Appointment.fromMap(_row(id: 'b', time: '12:00:00', minutes: 60));
      final afterwards = Appointment.fromMap(_row(id: 'c', time: '13:15:00', minutes: 30));
      final otherDay = Appointment.fromMap(_row(id: 'd', time: '12:00:00', minutes: 60, date: '2026-12-02'));
      expect(a.overlaps(overlapping), isTrue);
      expect(a.overlaps(afterwards), isFalse); // touching is not overlapping
      expect(a.overlaps(otherDay), isFalse);
    });

    test('status names match the database values', () {
      for (final s in AppointmentStatus.values) {
        expect(AppointmentStatus.fromDb(s.dbValue), s);
      }
    });

    test('time helpers', () {
      expect(displayTime('14:05'), '02:05 PM');
      expect(displayTime('00:00'), '12:00 AM');
      expect(minutesOfDay('14:05'), 845);
    });
  });
}
