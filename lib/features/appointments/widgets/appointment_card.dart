import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../models/appointment.dart';

/// Customer-side appointment card with policy-aware action buttons.
class AppointmentCard extends StatelessWidget {
  final Appointment appointment;
  final VoidCallback onTap;
  final VoidCallback? onReschedule;
  final VoidCallback? onCancel;

  const AppointmentCard({
    super.key,
    required this.appointment,
    required this.onTap,
    this.onReschedule,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final a = appointment;
    final canChange = a.status == AppointmentStatus.confirmed;

    String? footnote;
    if (a.status == AppointmentStatus.pending) footnote = 'Awaiting owner approval';
    if (a.status == AppointmentStatus.cancellationRequested) {
      footnote = 'Waiting for the salon to respond';
    }
    if (a.status == AppointmentStatus.rescheduleRequested) {
      footnote = 'New time awaiting approval';
    }

    return AppCard(
      onTap: onTap,
      shadow: true,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.paleRose,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      DateFormat('MMM').format(a.date).toUpperCase(),
                      style: text.labelSmall?.copyWith(
                        color: AppColors.rose,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      DateFormat('dd').format(a.date),
                      style: text.titleLarge?.copyWith(
                        color: AppColors.deepRose,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusChip.forStatus(a.status),
                    const SizedBox(height: 6),
                    Text(
                      '${DateFormat('EEE').format(a.date)} · ${a.time}',
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      a.servicesSummary,
                      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      '${a.services.length} service${a.services.length == 1 ? '' : 's'} · ${formatPkr(a.totalPrice)}',
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (canChange) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Reschedule',
                    kind: AppButtonKind.secondary,
                    small: true,
                    onPressed: onReschedule,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: 'Cancel',
                    kind: AppButtonKind.danger,
                    small: true,
                    onPressed: onCancel,
                  ),
                ),
              ],
            ),
          ] else if (footnote != null) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: AppColors.muted),
                const SizedBox(width: 8),
                Expanded(child: Text(footnote, style: text.bodySmall?.copyWith(color: AppColors.muted))),
                if (a.status == AppointmentStatus.pending && onCancel != null)
                  TextButton(
                    onPressed: onCancel,
                    child: const Text('Withdraw', style: TextStyle(color: AppColors.danger)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
