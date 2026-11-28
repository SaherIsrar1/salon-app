import 'package:flutter/foundation.dart';

import '../../../core/utils/error_text.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../appointments/models/appointment.dart';
import '../../deals/models/offer.dart';
import '../../services/models/salon_service.dart';

/// Result of submitting a booking request.
class SubmitResult {
  final String? appointmentId;
  final String? error;
  const SubmitResult({this.appointmentId, this.error});
  bool get ok => error == null;
}

/// Holds everything the customer picks while booking:
/// services -> date -> time -> review -> submit.
/// Which times are free is decided by the database, never by the app.
class BookingViewModel extends ChangeNotifier {
  BookingViewModel({AppointmentsRepository? repository}) : _repo = repository ?? AppointmentsRepository();

  final AppointmentsRepository _repo;
  final List<SalonService> _selected = [];
  Offer? _offer; // set when the customer started from a deal
  DateTime? _date;
  String? _time24;
  List<SlotOption> _slots = [];
  bool _loadingSlots = false;
  String? _slotsError;
  bool _submitting = false;

  List<SalonService> get selected => List.unmodifiable(_selected);
  DateTime? get date => _date;
  String? get selectedTime => _time24; // "HH:mm"
  String? get timeLabel => _time24 == null ? null : displayTime(_time24!);
  List<SlotOption> get slots => _slots;
  bool get loadingSlots => _loadingSlots;
  String? get slotsError => _slotsError;
  bool get submitting => _submitting;

  Offer? get offer => _offer;

  bool isSelected(String serviceId) => _selected.any((s) => s.id == serviceId);

  /// Normal price of the chosen services.
  int get regularPrice => _selected.fold(0, (sum, s) => sum + s.price);

  /// PKR saved by the deal (0 when no deal). The server calculates the real amount again.
  int get discount => _offer == null ? 0 : (regularPrice - _offer!.price).clamp(0, regularPrice);

  /// What the customer will pay: the deal price when a deal is used, otherwise the normal price.
  int get totalPrice => regularPrice - discount;
  int get totalMinutes => _selected.fold(0, (sum, s) => sum + s.durationMinutes);
  bool get hasServices => _selected.isNotEmpty;
  bool get canContinueFromTime => _date != null && _time24 != null;

  /// The next 7 days, starting tomorrow. (The database also enforces the salon's booking window.)
  List<DateTime> get availableDates {
    final today = DateTime.now();
    return List.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day).add(Duration(days: i + 1)),
    );
  }

  /// "Book this deal": selects exactly the deal's services and remembers the deal.
  /// Returns an error message if the deal cannot be booked right now.
  String? startFromOffer(Offer offer, List<SalonService> allServices) {
    if (offer.serviceIds.isEmpty) return 'This deal is not ready for booking yet. Please ask the salon.';
    final chosen = <SalonService>[];
    for (final id in offer.serviceIds) {
      final match = allServices.where((s) => s.id == id && s.isActive);
      if (match.isEmpty) return 'This deal is not available right now (one of its services is hidden).';
      chosen.add(match.first);
    }
    _selected
      ..clear()
      ..addAll(chosen);
    _offer = offer;
    _date = null;
    _time24 = null;
    _slots = [];
    notifyListeners();
    return null;
  }

  void toggleService(SalonService service) {
    // Changing the services turns it back into a normal booking at normal prices.
    _offer = null;
    if (isSelected(service.id)) {
      _selected.removeWhere((s) => s.id == service.id);
    } else {
      _selected.add(service);
    }
    notifyListeners();
  }

  Future<void> selectDate(DateTime value) async {
    _date = value;
    _time24 = null; // the free times depend on the day
    await loadSlots();
  }

  /// Asks the database which times are free for this date and the chosen services.
  Future<void> loadSlots() async {
    if (_date == null || totalMinutes == 0) return;
    _loadingSlots = true;
    _slotsError = null;
    notifyListeners();
    try {
      _slots = await _repo.availableSlots(_date!, totalMinutes);
      final stillFree = _slots.any((s) => s.time24 == _time24 && s.isAvailable);
      if (!stillFree) _time24 = null;
    } catch (e) {
      _slots = [];
      _slotsError = friendlyError(e);
    }
    _loadingSlots = false;
    notifyListeners();
  }

  void selectTime(String time24) {
    final ok = _slots.any((s) => s.time24 == time24 && s.isAvailable);
    if (!ok) return;
    _time24 = time24;
    notifyListeners();
  }

  /// Sends the request. It is saved as PENDING: the owner must approve it.
  /// The server calculates the price and duration itself from the services table.
  Future<SubmitResult> submit() async {
    if (_date == null || _time24 == null || _selected.isEmpty) {
      return const SubmitResult(error: 'Please choose services, a date and a time.');
    }
    _submitting = true;
    notifyListeners();
    try {
      final id = await _repo.createAppointment(
        _date!,
        _time24!,
        _selected.map((s) => s.id).toList(),
        offerId: _offer?.id,
      );
      reset();
      return SubmitResult(appointmentId: id);
    } catch (e) {
      return SubmitResult(error: friendlyError(e));
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  void reset() {
    _selected.clear();
    _offer = null;
    _date = null;
    _time24 = null;
    _slots = [];
    _slotsError = null;
    notifyListeners();
  }
}
