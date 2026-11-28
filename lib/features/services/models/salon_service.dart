import '../../../core/config/supabase_client.dart';

/// One service the salon offers (a row of the `services` table).
class SalonService {
  final String id; // empty for a service that has not been saved yet
  final String name;
  final String description;
  final String category; // Hair, Skin, Makeup, Bridal
  final int durationMinutes;
  final int price; // PKR
  final int photoSeed; // picks the placeholder colour while there is no real photo
  final String? photoPath; // file inside the `salon-media` storage bucket
  final List<String> included;
  final bool isActive;

  const SalonService({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.durationMinutes,
    required this.price,
    this.photoSeed = 0,
    this.photoPath,
    this.included = const [],
    this.isActive = true,
  });

  factory SalonService.fromMap(Map<String, dynamic> m) => SalonService(
        id: m['id'] as String,
        name: m['name'] as String,
        description: (m['description'] as String?) ?? '',
        category: (m['category'] as String?) ?? 'Hair',
        durationMinutes: m['duration_minutes'] as int,
        price: m['price'] as int,
        photoSeed: (m['photo_seed'] as int?) ?? 0,
        photoPath: m['photo_path'] as String?,
        included: List<String>.from((m['included'] as List?) ?? const []),
        isActive: (m['is_active'] as bool?) ?? true,
      );

  /// Columns written to the database (the id and photo path are handled separately).
  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'category': category,
        'duration_minutes': durationMinutes,
        'price': price,
        'is_active': isActive,
      };

  /// Public web address of the photo, or null if the owner has not uploaded one.
  String? get photoUrl =>
      photoPath == null ? null : supabase.storage.from('salon-media').getPublicUrl(photoPath!);

  SalonService copyWith({
    String? name,
    String? description,
    String? category,
    int? durationMinutes,
    int? price,
    bool? isActive,
    String? photoPath,
  }) =>
      SalonService(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        category: category ?? this.category,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        price: price ?? this.price,
        photoSeed: photoSeed,
        photoPath: photoPath ?? this.photoPath,
        included: included,
        isActive: isActive ?? this.isActive,
      );
}
