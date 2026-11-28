import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/photo_placeholder.dart';
import '../models/offer.dart';

/// Compact offer row used on the Home screen.
class OfferTile extends StatelessWidget {
  final Offer offer;
  final VoidCallback? onTap;
  final Widget? trailing; // e.g. the owner's menu button
  const OfferTile({super.key, required this.offer, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      color: AppColors.paleRose,
      borderColor: null,
      child: Row(
        children: [
          PhotoPlaceholder(width: 84, height: 92, radius: 14, seed: offer.photoSeed, imageUrl: offer.photoUrl),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  offer.tag,
                  style: text.labelSmall?.copyWith(
                    color: AppColors.deepRose,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(offer.title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                Text(offer.validity, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      formatPkr(offer.price),
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.deepRose,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatPkr(offer.oldPrice),
                      style: text.bodySmall?.copyWith(
                        color: AppColors.muted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Large offer card used on the Deals screen.
class OfferCard extends StatelessWidget {
  final Offer offer;
  final VoidCallback onBook;
  const OfferCard({super.key, required this.offer, required this.onBook});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.rose.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PhotoPlaceholder(
              height: 140, radius: 0, seed: offer.photoSeed, width: double.infinity, imageUrl: offer.photoUrl),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.deepRose,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        offer.tag,
                        style: text.labelSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.schedule, size: 14, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Text(offer.validity, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                  ],
                ),
                const SizedBox(height: 10),
                Text(offer.title, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      formatPkr(offer.price),
                      style: text.titleMedium?.copyWith(
                        color: AppColors.deepRose,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      formatPkr(offer.oldPrice),
                      style: text.bodySmall?.copyWith(
                        color: AppColors.muted,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ),
                if (offer.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(offer.description, style: text.bodySmall?.copyWith(color: AppColors.muted, height: 1.5)),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in offer.serviceNames)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.paleRose,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          s,
                          style: text.labelSmall?.copyWith(
                            color: AppColors.deepRose,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Terms: one offer per appointment. Cannot be combined.',
                  style: text.labelSmall?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                AppButton(label: 'Book this deal', onPressed: onBook),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
