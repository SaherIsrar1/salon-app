import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../appointments/models/appointment.dart';

/// One assigned appointment in the staff lists: time, customer, services and status.
class StaffAppointmentCard extends StatelessWidget {
  final Appointment appointment;
  final bool showDate;
  final VoidCallback onTap;

  const StaffAppointmentCard({super.key, required this.appointment, required this.onTap, this.showDate = false});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final a = appointment;
    return AppCard(
      onTap: onTap,
      radius: 16,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 66,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.time,
                    style: text.labelLarge?.copyWith(color: AppColors.deepRose, fontWeight: FontWeight.w700)),
                Text(formatDuration(a.totalMinutes), style: text.labelSmall?.copyWith(color: AppColors.muted)),
                if (showDate)
                  Text(formatShortDate(a.date), style: text.labelSmall?.copyWith(color: AppColors.muted)),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.customerName, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                Text(a.servicesSummary, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                const SizedBox(height: 6),
                StatusChip.forStatus(a.status),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
