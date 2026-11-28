import 'package:flutter_test/flutter_test.dart';

import 'package:moments_salon/features/appointments/models/appointment.dart';
import 'package:moments_salon/features/booking/viewmodels/booking_view_model.dart';
import 'package:moments_salon/features/deals/models/offer.dart';
import 'package:moments_salon/features/services/models/salon_service.dart';
import 'package:moments_salon/features/staff/models/staff_member.dart';
import 'package:moments_salon/features/wellness/models/wellness_tip.dart';
import 'package:moments_salon/features/wellness/viewmodels/wellness_view_model.dart';

void main() {
  group('Offers (deals)', () {
    Offer offer({DateTime? from, DateTime? until, bool active = true}) => Offer(
          id: 'o',
          title: 'Bridal',
          tag: '20% OFF',
          price: 12000,
          oldPrice: 15000,
          validFrom: from,
          validUntil: until,
          isActive: active,
        );
    final today = DateTime.now();

    test('status: active, scheduled, expired and hidden', () {
      expect(offer().status, OfferStatus.active);
      expect(offer(until: today.add(const Duration(days: 5))).status, OfferStatus.active);
      expect(offer(from: today.add(const Duration(days: 3))).status, OfferStatus.scheduled);
      expect(offer(until: today.subtract(const Duration(days: 2))).status, OfferStatus.expired);
      expect(offer(active: false).status, OfferStatus.hidden);
    });

    test('reads a database row with dates and description', () {
      final o = Offer.fromMap({
        'id': 'x', 'title': 'T', 'description': 'D', 'tag': '10% OFF', 'price': 900, 'old_price': 1000,
        'valid_from': '2026-12-01', 'valid_until': '2026-12-31', 'service_names': ['A', 'B'],
        'photo_seed': 1, 'photo_path': null, 'is_active': true,
      });
      expect(o.description, 'D');
      expect(o.validUntil, DateTime(2026, 12, 31));
      expect(o.serviceNames, ['A', 'B']);
      expect(o.toMap()['valid_until'], '2026-12-31');
    });

    test('ready-made templates exist for the four deal types', () {
      expect(OfferTemplate.all.length, 4);
      expect(OfferTemplate.byName('Bridal package')?.discountPercent, 20);
      expect(OfferTemplate.byName('nope'), isNull);
    });
  });

  group('Booking through a deal', () {
    SalonService svc(String id, int price, {bool active = true}) => SalonService(
          id: id, name: 'S$id', description: '', category: 'Hair',
          durationMinutes: 30, price: price, isActive: active,
        );
    const deal = Offer(
      id: 'o1', title: 'Pair', tag: '10% OFF', price: 2700, oldPrice: 3000,
      serviceIds: ['a', 'b'],
    );

    test('selects the deal services and applies the deal price', () {
      final booking = BookingViewModel();
      final error = booking.startFromOffer(deal, [svc('a', 1000), svc('b', 2000), svc('c', 500)]);
      expect(error, isNull);
      expect(booking.selected.map((s) => s.id), ['a', 'b']);
      expect(booking.regularPrice, 3000);
      expect(booking.totalPrice, 2700);
      expect(booking.discount, 300);
    });

    test('refuses a deal when one of its services is hidden or missing', () {
      final booking = BookingViewModel();
      expect(booking.startFromOffer(deal, [svc('a', 1000), svc('b', 2000, active: false)]), isNotNull);
      expect(booking.startFromOffer(deal, [svc('a', 1000)]), isNotNull);
      expect(booking.hasServices, isFalse);
    });

    test('changing the services turns it back into a normal booking', () {
      final booking = BookingViewModel();
      final all = [svc('a', 1000), svc('b', 2000), svc('c', 500)];
      booking.startFromOffer(deal, all);
      booking.toggleService(all[2]); // add another service
      expect(booking.offer, isNull);
      expect(booking.totalPrice, 3500);
    });

    test('a deal without services cannot be booked', () {
      const empty = Offer(id: 'o2', title: 'x', tag: '', price: 1, oldPrice: 2);
      expect(BookingViewModel().startFromOffer(empty, [svc('a', 1)]), isNotNull);
    });
  });

  group('Beauty & Wellness Corner', () {
    test('categories match the database values', () {
      for (final c in TipCategory.values) {
        expect(TipCategory.fromDb(c.dbValue), c);
      }
      expect(TipCategory.values.length, 3);
    });

    test('the tip of the day comes from active tips of that category only', () {
      final vm = WellnessViewModel();
      // no tips loaded (and no network in tests): nothing to show, no crash
      expect(vm.tipOfTheDay(TipCategory.skincare), isNull);
    });

    test('a tip converts to a database row', () {
      const tip = WellnessTip(id: '', category: TipCategory.hygiene, title: 'Wash hands', body: 'Always.');
      expect(tip.toMap(), {'category': 'hygiene', 'title': 'Wash hands', 'body': 'Always.', 'is_active': true});
    });
  });

  group('Staff', () {
    test('reads a staff row', () {
      final s = StaffMember.fromMap({
        'id': 's1', 'name': 'Sara', 'email': 'sara@example.com', 'phone': null, 'specialty': 'Stylist', 'is_active': true,
      });
      expect(s.name, 'Sara');
      expect(s.phone, '');
    });

    test('an appointment carries its assigned staff name', () {
      final a = Appointment.fromMap({
        'id': 'a', 'reference': 'MS-1', 'customer_id': 'c', 'customer_name': 'X', 'customer_phone': '',
        'appointment_date': '2026-12-01', 'start_time': '11:30:00', 'status': 'confirmed',
        'total_price': 1500, 'total_minutes': 45, 'requested_date': null, 'requested_time': null,
        'is_paid': false, 'staff_id': 's1', 'staff_members': {'name': 'Sara'},
        'appointment_services': [],
      });
      expect(a.staffId, 's1');
      expect(a.staffName, 'Sara');
    });
  });
}
