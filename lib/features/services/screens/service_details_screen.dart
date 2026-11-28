import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/photo_placeholder.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../booking/viewmodels/booking_view_model.dart';
import '../../reviews/viewmodels/reviews_view_model.dart';
import '../viewmodels/services_view_model.dart';

/// Large photo, description, price, duration and "Add to appointment".
class ServiceDetailsScreen extends StatelessWidget {
  final String serviceId;
  const ServiceDetailsScreen({super.key, required this.serviceId});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final service = context.watch<ServicesViewModel>().byId(serviceId);
    final booking = context.watch<BookingViewModel>();
    final reviews = context.watch<ReviewsViewModel>();

    if (service == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Service not found')),
      );
    }
    final added = booking.isSelected(service.id);

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Stack(
                  children: [
                    PhotoPlaceholder(
                      height: 270,
                      width: double.infinity,
                      radius: 0,
                      seed: service.photoSeed,
                      imageUrl: service.photoUrl,
                    ),
                    Positioned(
                      top: MediaQuery.of(context).padding.top + 12,
                      left: 16,
                      child: RoundIconButton(
                        icon: Icons.arrow_back,
                        background: AppColors.white,
                        onTap: () => context.pop(),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              service.name,
                              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            formatPkr(service.price),
                            style: text.titleMedium?.copyWith(
                              color: AppColors.deepRose,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(Icons.schedule, size: 16, color: AppColors.rose),
                          const SizedBox(width: 5),
                          Text(
                            formatDuration(service.durationMinutes),
                            style: text.bodySmall?.copyWith(color: AppColors.muted),
                          ),
                          // The salon's real overall rating; hidden until the first review exists.
                          if (reviews.count > 0) ...[
                            const SizedBox(width: 16),
                            const Icon(Icons.star, size: 16, color: AppColors.warning),
                            const SizedBox(width: 5),
                            Text(
                              '${reviews.average} (${reviews.count} review${reviews.count == 1 ? '' : 's'})',
                              style: text.bodySmall?.copyWith(color: AppColors.muted),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        service.description,
                        style: text.bodySmall?.copyWith(color: AppColors.muted, height: 1.6),
                      ),
                      const SizedBox(height: 18),
                      Text("What's included",
                          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      for (final item in service.included)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: AppColors.paleRose,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.check, size: 13, color: AppColors.deepRose),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(item, style: text.bodySmall)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          BottomActionBar(
            child: AppButton(
              label: added ? 'Remove from appointment' : 'Add to appointment',
              icon: added ? Icons.remove : Icons.add,
              kind: added ? AppButtonKind.secondary : AppButtonKind.primary,
              onPressed: () {
                booking.toggleService(service);
                if (!added) context.pop();
              },
            ),
          ),
        ],
      ),
    );
  }
}
