/// The salon's details and booking rules (the single row of the `salon_settings` table).
class SalonSettings {
  final String salonName;
  final String branch;
  final String? description; // the "about us" text
  final String? address;
  final String? phone;
  final String? whatsapp;
  final String? email;
  final String openTime; // "HH:mm"
  final String closeTime; // "HH:mm"
  final List<int> closedWeekdays; // 0 = Sunday ... 6 = Saturday
  final int cancelHours;
  final int rescheduleHours;

  const SalonSettings({
    this.salonName = 'Moments Salon',
    this.branch = 'Pir Mahal',
    this.description,
    this.address,
    this.phone,
    this.whatsapp,
    this.email,
    this.openTime = '10:00',
    this.closeTime = '20:00',
    this.closedWeekdays = const [],
    this.cancelHours = 12,
    this.rescheduleHours = 12,
  });

  factory SalonSettings.fromMap(Map<String, dynamic> m) {
    String hhmm(String t) => t.length >= 5 ? t.substring(0, 5) : t;
    return SalonSettings(
      salonName: (m['salon_name'] as String?) ?? 'Moments Salon',
      branch: (m['branch'] as String?) ?? 'Pir Mahal',
      description: m['description'] as String?,
      address: m['address'] as String?,
      phone: m['phone'] as String?,
      whatsapp: m['whatsapp'] as String?,
      email: m['email'] as String?,
      openTime: hhmm(m['open_time'] as String),
      closeTime: hhmm(m['close_time'] as String),
      closedWeekdays: List<int>.from((m['closed_weekdays'] as List?) ?? const []),
      cancelHours: m['cancel_hours'] as int,
      rescheduleHours: m['reschedule_hours'] as int,
    );
  }

  Map<String, dynamic> toUpdateMap() => {
        'description': description,
        'address': address,
        'phone': phone,
        'whatsapp': whatsapp,
        'email': email,
        'open_time': openTime,
        'close_time': closeTime,
        'closed_weekdays': closedWeekdays,
        'cancel_hours': cancelHours,
        'reschedule_hours': rescheduleHours,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

  SalonSettings copyWith({
    String? description,
    String? address,
    String? phone,
    String? whatsapp,
    String? email,
    String? openTime,
    String? closeTime,
    List<int>? closedWeekdays,
    int? cancelHours,
    int? rescheduleHours,
  }) =>
      SalonSettings(
        salonName: salonName,
        branch: branch,
        description: description ?? this.description,
        address: address ?? this.address,
        phone: phone ?? this.phone,
        whatsapp: whatsapp ?? this.whatsapp,
        email: email ?? this.email,
        openTime: openTime ?? this.openTime,
        closeTime: closeTime ?? this.closeTime,
        closedWeekdays: closedWeekdays ?? this.closedWeekdays,
        cancelHours: cancelHours ?? this.cancelHours,
        rescheduleHours: rescheduleHours ?? this.rescheduleHours,
      );
}
