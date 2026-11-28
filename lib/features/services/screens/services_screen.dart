import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../booking/viewmodels/booking_view_model.dart';
import '../viewmodels/services_view_model.dart';
import '../widgets/service_card.dart';

/// Step 1 of booking: browse services by category and tick the ones you want.
class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final servicesVm = context.watch<ServicesViewModel>();
    final booking = context.watch<BookingViewModel>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Text(
                'Our services',
                style: text.headlineSmall?.copyWith(
                  color: AppColors.deepRose,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 14),
            // category chips
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: ServicesViewModel.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final category = ServicesViewModel.categories[i];
                  final selected = category == servicesVm.category;
                  return ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) => servicesVm.selectCategory(category),
                    selectedColor: AppColors.rose,
                    backgroundColor: AppColors.white,
                    side: BorderSide(color: selected ? AppColors.rose : AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    labelStyle: text.labelLarge?.copyWith(
                      color: selected ? Colors.white : AppColors.charcoal,
                      fontWeight: FontWeight.w500,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: servicesVm.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                      itemCount: servicesVm.visible.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final service = servicesVm.visible[i];
                        return ServiceCard(
                          service: service,
                          selected: booking.isSelected(service.id),
                          onTap: () => context.push('/service/${service.id}'),
                          onToggle: () => booking.toggleService(service),
                        );
                      },
                    ),
            ),
            // Summary bar appears once at least one service is chosen.
            if (booking.hasServices)
              BottomActionBar(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${booking.selected.length} service${booking.selected.length == 1 ? '' : 's'} · ${formatDuration(booking.totalMinutes)}',
                            style: text.bodySmall?.copyWith(color: AppColors.muted),
                          ),
                          Text(
                            formatPkr(booking.totalPrice),
                            style: text.titleMedium?.copyWith(
                              color: AppColors.deepRose,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: AppButton(
                        label: 'Continue',
                        onPressed: () => context.push('/booking/date'),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
