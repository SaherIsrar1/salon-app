import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';

/// Approve / reject with the "availability is checked again on approval" rule.
/// Shared by the dashboard, the request list and the detail screen.
Future<void> approveAppointment(BuildContext context, Appointment a) async {
  final vm = context.read<AppointmentsViewModel>();
  // A quick hint from the data we already have. The database checks again when approving.
  if (vm.hasConflict(a)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Conflict: another confirmed appointment overlaps this time. Reject this request instead.'),
      ),
    );
    return;
  }
  await changeStatus(context, a, AppointmentStatus.confirmed, "${a.customerName}'s request is confirmed");
}

Future<void> rejectAppointment(BuildContext context, Appointment a) =>
    changeStatus(context, a, AppointmentStatus.rejected, "${a.customerName}'s request was rejected");

/// Changes a status through the database and shows the result (or the error) in a message.
/// Returns true when it worked.
Future<bool> changeStatus(
  BuildContext context,
  Appointment a,
  AppointmentStatus status,
  String successMessage, {
  bool applyRequested = true,
}) async {
  final error = await context
      .read<AppointmentsViewModel>()
      .setStatus(a.id, status, applyRequested: applyRequested);
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? successMessage)));
  }
  return error == null;
}

/// Card for one pending request with Approve / Reject buttons.
class RequestCard extends StatelessWidget {
  final Appointment appointment;
  final VoidCallback onTap;
  const RequestCard({super.key, required this.appointment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final a = appointment;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              InitialsAvatar(name: a.customerName),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.customerName,
                        style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    Text(a.servicesSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: AppColors.muted)),
                    Text(
                      '${formatShortDate(a.date)}, ${a.time} · ${formatPkr(a.totalPrice)}',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.deepRose,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Approve',
                  icon: Icons.check,
                  kind: AppButtonKind.success,
                  small: true,
                  onPressed: () => approveAppointment(context, a),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Reject',
                  icon: Icons.close,
                  kind: AppButtonKind.danger,
                  small: true,
                  onPressed: () => rejectAppointment(context, a),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
