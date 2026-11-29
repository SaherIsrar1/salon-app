import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../reviews/viewmodels/reviews_view_model.dart';
import '../../reviews/widgets/review_widgets.dart';
import '../models/appointment.dart';
import '../viewmodels/appointments_view_model.dart';
import '../widgets/appointment_actions.dart';

/// Full details of one appointment (customer view).
class AppointmentDetailsScreen extends StatelessWidget {
  final String appointmentId;
  const AppointmentDetailsScreen({super.key, required this.appointmentId});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<AppointmentsViewModel>();
    final reviews = context.watch<ReviewsViewModel>();
    final a = vm.byId(appointmentId);

    if (a == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Appointment not found')));
    }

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

    final statusColor = a.status.color;
    final bannerText = switch (a.status) {
      AppointmentStatus.pending => 'Waiting for the salon to approve your request.',
      AppointmentStatus.confirmed => 'Your appointment is approved by the salon.',
      AppointmentStatus.completed => 'Thank you for visiting Moments Salon.',
      AppointmentStatus.cancellationRequested => 'The salon is reviewing your cancellation request.',
      AppointmentStatus.rescheduleRequested => 'The salon is reviewing your new time.',
      AppointmentStatus.rejected => 'The salon could not accept this request.',
      AppointmentStatus.cancelled => 'This appointment was cancelled.',
      AppointmentStatus.noShow => 'This appointment was marked as a no-show.',
    };

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Appointment details'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.tint(statusColor),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: statusColor),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.status.label,
                                style: text.titleSmall?.copyWith(
                                    color: statusColor, fontWeight: FontWeight.w600)),
                            Text(bannerText,
                                style: text.labelSmall?.copyWith(color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      row('Reference', a.reference),
                      row('Date', formatLongDate(a.date)),
                      row('Time', '${a.time} (${formatDuration(a.totalMinutes)})'),
                      const Divider(height: 20),
                      for (final s in a.services) row(s.name, formatPkr(s.price)),
                      if (a.discount > 0) row('Deal: ${a.offerTitle ?? 'discount'}', '- ${formatPkr(a.discount)}'),
                      const Divider(height: 20),
                      row('Total', formatPkr(a.totalPrice), bold: true),
                      row('Payment', a.isPaid ? 'Paid in cash' : 'Cash at salon · Unpaid'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('Status history',
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                _HistoryRow(title: 'Request submitted', color: AppColors.rose),
                if (a.status != AppointmentStatus.pending)
                  _HistoryRow(title: a.status.label, color: statusColor),
                if (reviews.reviewFor(a.id) != null) ...[
                  const SizedBox(height: 16),
                  Text('Your review', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  AppCard(padding: const EdgeInsets.all(14), child: ReviewBody(review: reviews.reviewFor(a.id)!)),
                ],
                const SizedBox(height: 14),
                Text(
                  'You can request a change or cancellation up to 12 hours before your '
                  'appointment. The salon must approve your request.',
                  style: text.labelSmall?.copyWith(color: AppColors.muted, height: 1.6),
                ),
                const SizedBox(height: 14),
                AppButton(
                  label: 'Message the salon',
                  icon: Icons.chat_bubble_outline,
                  kind: AppButtonKind.secondary,
                  onPressed: () => context.push('/chat'),
                ),
              ],
            ),
          ),
          if (a.status == AppointmentStatus.confirmed)
            BottomActionBar(
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Reschedule',
                      kind: AppButtonKind.secondary,
                      onPressed: () => showRescheduleSheet(context, a),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Cancel',
                      kind: AppButtonKind.danger,
                      onPressed: () => confirmCancellation(context, a),
                    ),
                  ),
                ],
              ),
            ),
          if (a.status == AppointmentStatus.pending)
            BottomActionBar(
              child: AppButton(
                label: 'Withdraw request',
                kind: AppButtonKind.danger,
                onPressed: () => confirmCancellation(context, a),
              ),
            ),
          if (a.status == AppointmentStatus.completed && !reviews.hasReviewed(a.id))
            BottomActionBar(
              child: AppButton(
                label: 'Write a review',
                icon: Icons.star_outline,
                onPressed: () => context.push('/review/${a.id}'),
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final String title;
  final Color color;
  const _HistoryRow({required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 12),
          Text(title, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
