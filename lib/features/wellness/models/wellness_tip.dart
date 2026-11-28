import 'package:material_ui/material_ui.dart';

/// The three sections of the Beauty & Wellness Corner (from the project proposal).
enum TipCategory {
  skincare('skincare', 'Skincare tips', Icons.spa_outlined),
  haircare('haircare', 'Haircare tips', Icons.content_cut),
  hygiene('hygiene', 'Basic hygiene tips', Icons.clean_hands_outlined);

  final String dbValue;
  final String label;
  final IconData icon;
  const TipCategory(this.dbValue, this.label, this.icon);

  static TipCategory fromDb(String v) =>
      TipCategory.values.firstWhere((c) => c.dbValue == v, orElse: () => TipCategory.skincare);
}

/// One tip (a row of the `wellness_tips` table).
class WellnessTip {
  final String id; // empty for a tip that has not been saved yet
  final TipCategory category;
  final String title;
  final String body;
  final bool isActive;

  const WellnessTip({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    this.isActive = true,
  });

  factory WellnessTip.fromMap(Map<String, dynamic> m) => WellnessTip(
        id: m['id'] as String,
        category: TipCategory.fromDb(m['category'] as String),
        title: m['title'] as String,
        body: (m['body'] as String?) ?? '',
        isActive: (m['is_active'] as bool?) ?? true,
      );

  Map<String, dynamic> toMap() => {
        'category': category.dbValue,
        'title': title,
        'body': body,
        'is_active': isActive,
      };

  WellnessTip copyWith({TipCategory? category, String? title, String? body, bool? isActive}) => WellnessTip(
        id: id,
        category: category ?? this.category,
        title: title ?? this.title,
        body: body ?? this.body,
        isActive: isActive ?? this.isActive,
      );
}
