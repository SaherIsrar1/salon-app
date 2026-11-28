import 'package:intl/intl.dart';

import '../../../core/config/supabase_client.dart';

/// Where an offer is in its life, as the owner sees it.
enum OfferStatus { active, scheduled, expired, hidden }

/// A deal / offer created by the owner (a row of the `offers` table).
class Offer {
  final String id; // empty for an offer that has not been saved yet
  final String title;
  final String description;
  final String tag; // "20% OFF"
  final int price; // PKR offer price
  final int oldPrice; // PKR normal price
  final DateTime? validFrom;
  final DateTime? validUntil;
  final List<String> serviceNames;
  final List<String> serviceIds; // the services this deal is made of (booking a deal selects them)
  final int photoSeed;
  final String? photoPath; // file inside the salon-media bucket
  final bool isActive;

  const Offer({
    required this.id,
    required this.title,
    this.description = '',
    required this.tag,
    required this.price,
    required this.oldPrice,
    this.validFrom,
    this.validUntil,
    this.serviceNames = const [],
    this.serviceIds = const [],
    this.photoSeed = 0,
    this.photoPath,
    this.isActive = true,
  });

  factory Offer.fromMap(Map<String, dynamic> m) => Offer(
        id: m['id'] as String,
        title: m['title'] as String,
        description: (m['description'] as String?) ?? '',
        tag: (m['tag'] as String?) ?? '',
        price: m['price'] as int,
        oldPrice: m['old_price'] as int,
        validFrom: m['valid_from'] == null ? null : DateTime.parse(m['valid_from'] as String),
        validUntil: m['valid_until'] == null ? null : DateTime.parse(m['valid_until'] as String),
        serviceNames: List<String>.from((m['service_names'] as List?) ?? const []),
        serviceIds: List<String>.from((m['service_ids'] as List?) ?? const []),
        photoSeed: (m['photo_seed'] as int?) ?? 0,
        photoPath: m['photo_path'] as String?,
        isActive: (m['is_active'] as bool?) ?? true,
      );

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toMap() => {
        'title': title,
        'description': description,
        'tag': tag,
        'price': price,
        'old_price': oldPrice,
        'valid_from': validFrom == null ? null : _date(validFrom!),
        'valid_until': validUntil == null ? null : _date(validUntil!),
        'validity_label': validity,
        'service_names': serviceNames,
        'service_ids': serviceIds,
        'photo_seed': photoSeed,
        'is_active': isActive,
      };

  /// "Until 31 Dec" / "From 5 Dec" / "Limited time"
  String get validity {
    if (validUntil != null) return 'Until ${DateFormat('d MMM').format(validUntil!)}';
    if (validFrom != null) return 'From ${DateFormat('d MMM').format(validFrom!)}';
    return 'Limited time';
  }

  String? get photoUrl => photoPath == null ? null : supabase.storage.from('salon-media').getPublicUrl(photoPath!);

  OfferStatus get status {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (!isActive) return OfferStatus.hidden;
    if (validUntil != null && validUntil!.isBefore(today)) return OfferStatus.expired;
    if (validFrom != null && validFrom!.isAfter(today)) return OfferStatus.scheduled;
    return OfferStatus.active;
  }

  Offer copyWith({bool? isActive}) => Offer(
        id: id,
        title: title,
        description: description,
        tag: tag,
        price: price,
        oldPrice: oldPrice,
        validFrom: validFrom,
        validUntil: validUntil,
        serviceNames: serviceNames,
        serviceIds: serviceIds,
        photoSeed: photoSeed,
        photoPath: photoPath,
        isActive: isActive ?? this.isActive,
      );
}

/// A ready-made starting point for a new deal (from the project proposal).
class OfferTemplate {
  final String name;
  final String title;
  final String description;
  final int discountPercent;
  final int validDays;

  const OfferTemplate(this.name, this.title, this.description, this.discountPercent, this.validDays);

  static const all = [
    OfferTemplate('Bridal package', 'Bridal Glow Package',
        'Complete bridal makeup, hair styling and facial for your big day.', 20, 60),
    OfferTemplate('Festival special', 'Festival Special',
        'Get festival-ready with a special offer on selected services.', 15, 14),
    OfferTemplate('Weekday hair', 'Weekday Hair Offer',
        'A discount on hair services from Monday to Friday.', 10, 30),
    OfferTemplate('First visit', 'First Visit Offer',
        'A welcome discount for new customers on their first visit.', 10, 90),
  ];

  static OfferTemplate? byName(String? name) {
    for (final t in all) {
      if (t.name == name) return t;
    }
    return null;
  }
}
