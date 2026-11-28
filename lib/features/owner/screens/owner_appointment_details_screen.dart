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
import '../../staff/viewmodels/staff_view_model.dart';
import '../widgets/request_card.dart';

/// Owner view of one appointment: customer, services, payment and decision buttons.
class OwnerAppointmentDetailsScreen extends StatelessWidget {
  final String appointmentId;
  const OwnerAppointmentDetailsScreen({super.key, required this.appointmentId});

  /// Bottom sheet with the active staff; picking one assigns them (and notifies them).
  Future<void> _pickStaff(BuildContext context, Appointment a) async {
    final staff = context.read<StaffViewModel>().active;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Assign staff',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      color: AppColors.deepRose, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              if (staff.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('No staff yet. Add staff from More > Staff first.'),
                ),
              for (final s in staff)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: InitialsAvatar(name: s.name, size: 40, filled: a.staffId == s.id),
                  title: Text(s.name),
                  subtitle: s.specialty.isEmpty ? null : Text(s.specialty),
                  trailing: a.staffId == s.id ? const Icon(Icons.check, color: AppColors.success) : null,
                  onTap: () => Navigator.pop(ctx, s.id),
                ),
              if (a.staffId != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_off_outlined, color: AppColors.danger),
                  title: const Text('Unassign', style: TextStyle(color: AppColors.danger)),
                  onTap: () => Navigator.pop(ctx, ''),
                ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    final error = await context.read<AppointmentsViewModel>().assignStaff(a.id, choice.isEmpty ? null : choice);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? (choice.isEmpty ? 'Staff unassigned' : 'Staff assigned'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<AppointmentsViewModel>();
    final a = vm.byId(appointmentId);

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
                      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                    )),
              ),
              Text(value,
                  style: text.bodySmall?.copyWith(
                    fontWeight: bold ? FontWeight.w600 : FontWeight.w500,
                    color: bold ? AppColors.deepRose : AppColors.charcoal,
                  )),
            ],
          ),
        );

    final conflict = a.status == AppointmentStatus.pending && vm.hasConflict(a);
    final canMarkPaid =
        !a.isPaid && (a.status == AppointmentStatus.confirmed || a.status == AppointmentStatus.completed);

    Widget? bottom;
    if (a.status == AppointmentStatus.pending) {
      bottom = Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Approve',
              kind: AppButtonKind.success,
              onPressed: () => approveAppointment(context, a),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AppButton(
              label: 'Reject',
              kind: AppButtonKind.danger,
              onPressed: () async {
                await rejectAppointment(context, a);
              },
            ),
          ),
        ],
      );
    } else if (a.status == AppointmentStatus.confirmed) {
      bottom = Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Mark completed',
              onPressed: () => changeStatus(context, a, AppointmentStatus.completed, 'Marked as completed'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AppButton(
              label: 'No-show',
              kind: AppButtonKind.danger,
              onPressed: () => changeStatus(context, a, AppointmentStatus.noShow, 'Marked as a no-show'),
            ),
          ),
        ],
      );
    } else if (a.status == AppointmentStatus.cancellationRequested) {
      bottom = Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Accept cancel',
              kind: AppButtonKind.danger,
              onPressed: () => changeStatus(context, a, AppointmentStatus.cancelled, 'Appointment cancelled'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AppButton(
              label: 'Keep booking',
              kind: AppButtonKind.secondary,
              onPressed: () => changeStatus(context, a, AppointmentStatus.confirmed, 'Booking kept'),
            ),
          ),
        ],
      );
    } else if (a.status == AppointmentStatus.rescheduleRequested) {
      bottom = Row(
        children: [
          Expanded(
            child: AppButton(
              label: 'Approve new time',
              kind: AppButtonKind.success,
              onPressed: () => changeStatus(context, a, AppointmentStatus.confirmed, 'New time confirmed'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AppButton(
              label: 'Keep old time',
              kind: AppButtonKind.secondary,
              onPressed: () => changeStatus(context, a, AppointmentStatus.confirmed, 'Kept the original time',
                  applyRequested: false),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: Text('Request ${a.reference}'),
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
                    color: AppColors.paleRose,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      InitialsAvatar(name: a.customerName, size: 48, filled: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.customerName,
                                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                            Text(a.customerPhone,
                                style: text.bodySmall?.copyWith(color: AppColors.muted)),
                          ],
                        ),
                      ),
                      RoundIconButton(
                        icon: Icons.chat_bubble_outline,
                        iconColor: AppColors.deepRose,
                        background: AppColors.white,
                        onTap: () => context.push('/owner/chat/${a.customerId}'),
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
                          Expanded(
                            child: Text('Status',
                                style: text.bodySmall?.copyWith(color: AppColors.muted)),
                          ),
                          StatusChip.forStatus(a.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      row('Requested slot', '${formatShortDate(a.date)} · ${a.time}'),
                      if (a.requestedDate != null && a.requestedTime != null)
                        row('Customer wants to move to',
                            '${formatShortDate(a.requestedDate!)} · ${displayTime(a.requestedTime!)}'),
                      row('Duration', formatDuration(a.totalMinutes)),
                      const Divider(height: 20),
                      for (final s in a.services) row(s.name, formatPkr(s.price)),
                      if (a.discount > 0) row('Deal: ${a.offerTitle ?? 'discount'}', '- ${formatPkr(a.discount)}'),
                      const Divider(height: 20),
                      row('Quoted amount', formatPkr(a.totalPrice), bold: true),
                    ],
                  ),
                ),
                if (a.status == AppointmentStatus.pending) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.tint(conflict ? AppColors.danger : AppColors.success),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          conflict ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                          size: 20,
                          color: conflict ? AppColors.danger : AppColors.success,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            conflict
                                ? 'Conflict: another confirmed appointment overlaps this time.'
                                : 'No conflict found. Availability is checked again when you approve.',
                            style: text.labelSmall?.copyWith(height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                // Internal staff assignment (customers never choose staff).
                AppCard(
                  color: AppColors.softNeutral,
                  child: Row(
                    children: [
                      const Icon(Icons.badge_outlined, color: AppColors.deepRose),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Assigned staff',
                                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                            Text(a.staffName ?? 'Not assigned yet',
                                style: text.labelSmall?.copyWith(color: AppColors.muted)),
                          ],
                        ),
                      ),
                      AppButton(
                        label: a.staffName == null ? 'Assign' : 'Change',
                        kind: AppButtonKind.secondary,
                        small: true,
                        onPressed: () => _pickStaff(context, a),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                AppCard(
                  color: AppColors.softNeutral,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Cash payment',
                                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                            Text(
                              a.isPaid ? 'Received in cash' : 'Not received yet · pay at the salon',
                              style: text.labelSmall?.copyWith(color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                      if (a.isPaid)
                        const Icon(Icons.check_circle, color: AppColors.success)
                      else
                        AppButton(
                          label: 'Mark paid',
                          icon: Icons.check,
                          kind: AppButtonKind.secondary,
                          small: true,
                          onPressed: canMarkPaid
                              ? () async {
                                  final error = await vm.markPaid(a.id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(SnackBar(content: Text(error ?? 'Cash payment recorded')));
                                  }
                                }
                              : null,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (bottom != null) BottomActionBar(child: bottom),
        ],
      ),
    );
  }
}
