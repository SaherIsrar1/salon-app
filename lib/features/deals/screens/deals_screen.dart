import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../booking/viewmodels/booking_view_model.dart';
import '../../services/viewmodels/services_view_model.dart';
import '../viewmodels/offers_view_model.dart';
import '../widgets/offer_widgets.dart';

/// All active offers. "Book this deal" sends the customer to the Services tab.
class DealsScreen extends StatelessWidget {
  const DealsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<OffersViewModel>();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text(
              'Deals & offers',
              style: text.headlineSmall?.copyWith(
                color: AppColors.deepRose,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Limited-time offers from Moments Salon.',
              style: text.bodySmall?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            if (vm.isLoading) const Center(child: CircularProgressIndicator()),
            for (final offer in vm.offers) ...[
              OfferCard(
                offer: offer,
                // "Book this deal" selects the deal's services and its price, then goes to date and time.
                onBook: () {
                  final error = context
                      .read<BookingViewModel>()
                      .startFromOffer(offer, context.read<ServicesViewModel>().all);
                  if (error != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                  } else {
                    context.push('/booking/date');
                  }
                },
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}
