import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/photo_placeholder.dart';
import '../models/salon_service.dart';

/// Image-led card for one service. Tap the card for details, tap the round button to add/remove.
class ServiceCard extends StatelessWidget {
  final SalonService service;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  const ServiceCard({
    super.key,
    required this.service,
    required this.selected,
    required this.onTap,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      radius: 16,
      color: selected ? AppColors.paleRose : AppColors.white,
      borderColor: selected ? AppColors.rose : AppColors.border,
      child: Row(
        children: [
          PhotoPlaceholder(width: 84, height: 92, radius: 12, seed: service.photoSeed, imageUrl: service.photoUrl),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(service.name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 3),
                Text(
                  service.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 14, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Text(
                      formatDuration(service.durationMinutes),
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      formatPkr(service.price),
                      style: text.bodySmall?.copyWith(
                        color: AppColors.deepRose,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onToggle,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: selected ? AppColors.rose : AppColors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.rose),
              ),
              child: Icon(
                selected ? Icons.check : Icons.add,
                size: 18,
                color: selected ? Colors.white : AppColors.rose,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
