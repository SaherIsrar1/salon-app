import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../../core/widgets/status_chip.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';

/// Booking details for staff, with the two actions staff are allowed to take:
/// mark the appointment completed or no-show.
class StaffAppointmentDetailsScreen extends StatelessWidget {
  final String appointmentId;
  const StaffAppointmentDetailsScreen({super.key, required this.appointmentId});

  Future<void> _finish(BuildContext context, Appointment a, AppointmentStatus status, String done) async {
    final error = await context.read<AppointmentsViewModel>().staffSetStatus(a.id, status);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? done)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final a = context.watch<AppointmentsViewModel>().byId(appointmentId);

    if (a == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Appointment not found')));
    }

    Widget row(String label, String value, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    style: text.bodySmall?.copyWith(
                        color: bold ? AppColors.charcoal : AppColors.muted,
                        fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
              ),
              Text(value,
                  style: text.bodySmall?.copyWith(
                      fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
                      color: bold ? AppColors.deepRose : AppColors.charcoal)),
            ],
          ),
        );

    final canFinish = a.status == AppointmentStatus.confirmed;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: Text('Booking ${a.reference}'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.paleRose, borderRadius: BorderRadius.circular(18)),
                  child: Row(
                    children: [
                      InitialsAvatar(name: a.customerName, size: 48, filled: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.customerName, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                            Text(a.customerPhone.isEmpty ? 'No phone number' : a.customerPhone,
                                style: text.bodySmall?.copyWith(color: AppColors.muted)),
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
                      Row(
                        children: [
                          Expanded(child: Text('Status', style: text.bodySmall?.copyWith(color: AppColors.muted))),
                          StatusChip.forStatus(a.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      row('Date', formatLongDate(a.date)),
                      row('Time', '${a.time} (${formatDuration(a.totalMinutes)})'),
                      const Divider(height: 20),
                      for (final s in a.services) row('${s.name} · ${formatDuration(s.durationMinutes)}', formatPkr(s.price)),
                      if (a.discount > 0) row('Deal: ${a.offerTitle ?? 'discount'}', '- ${formatPkr(a.discount)}'),
                      const Divider(height: 20),
                      row('Quoted total', formatPkr(a.totalPrice), bold: true),
                      row('Payment', a.isPaid ? 'Paid in cash' : 'Cash at salon · not received yet'),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'The salon owner handles approvals and payments. You can mark a confirmed '
                  'appointment as completed or as a no-show.',
                  style: text.labelSmall?.copyWith(color: AppColors.muted, height: 1.6),
                ),
              ],
            ),
          ),
          if (canFinish)
            BottomActionBar(
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Mark completed',
                      onPressed: () => _finish(context, a, AppointmentStatus.completed, 'Marked as completed'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'No-show',
                      kind: AppButtonKind.danger,
                      onPressed: () => _finish(context, a, AppointmentStatus.noShow, 'Marked as a no-show'),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
