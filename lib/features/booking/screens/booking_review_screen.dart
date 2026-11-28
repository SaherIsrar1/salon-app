import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';
import '../viewmodels/booking_view_model.dart';
import '../widgets/booking_stepper.dart';

/// Step 3 of booking: review everything and submit the request.
/// The request is saved as PENDING. The owner must approve it.
class BookingReviewScreen extends StatelessWidget {
  const BookingReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final booking = context.watch<BookingViewModel>();

    Widget row(String label, String value, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: text.bodySmall?.copyWith(
                    color: bold ? AppColors.charcoal : AppColors.muted,
                    fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              Text(
                value,
                style: text.bodySmall?.copyWith(
                  fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
                  color: bold ? AppColors.deepRose : AppColors.charcoal,
                ),
              ),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Review request'),
      ),
      body: Column(
        children: [
          const BookingStepper(step: 3),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: [
                AppCard(
                  shadow: true,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SERVICES',
                        style: text.labelSmall?.copyWith(
                          color: AppColors.rose,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final s in booking.selected)
                        row('${s.name} · ${formatDuration(s.durationMinutes)}', formatPkr(s.price)),
                      if (booking.offer != null) ...[
                        const Divider(height: 20),
                        row('Regular price', formatPkr(booking.regularPrice)),
                        row('Deal: ${booking.offer!.title}', '- ${formatPkr(booking.discount)}'),
                      ],
                      const Divider(height: 20),
                      row('Total duration', formatDuration(booking.totalMinutes)),
                      if (booking.date != null) row('Date', formatLongDate(booking.date!)),
                      if (booking.timeLabel != null) row('Time', booking.timeLabel!),
                      const Divider(height: 20),
                      row('Estimated total', formatPkr(booking.totalPrice), bold: true),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.tint(AppColors.warning),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline, size: 20, color: AppColors.warning),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Owner approval required',
                                style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(
                              'This is a request, not a confirmed booking. You will be notified '
                              'once the salon responds. Payment is in cash at the salon.',
                              style: text.labelSmall?.copyWith(color: AppColors.muted, height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Cancellation policy: you can request cancellation up to 12 hours before '
                  'your appointment.',
                  style: text.labelSmall?.copyWith(color: AppColors.muted, height: 1.5),
                ),
              ],
            ),
          ),
          BottomActionBar(
            child: AppButton(
              label: 'Submit request',
              loading: booking.submitting,
              onPressed: () async {
                final result = await booking.submit();
                if (!context.mounted) return;
                if (result.ok) {
                  await context.read<AppointmentsViewModel>().load(silent: true);
                  if (context.mounted) context.go('/booking/success/${result.appointmentId}');
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.error!)));
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
