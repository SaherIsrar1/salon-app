import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';
import '../widgets/staff_appointment_card.dart';

/// All upcoming appointments assigned to this staff member, grouped by day.
class StaffScheduleScreen extends StatelessWidget {
  const StaffScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<AppointmentsViewModel>();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);

    final upcoming = vm.all
        .where((a) =>
            !a.date.isBefore(start) &&
            a.status != AppointmentStatus.rejected &&
            a.status != AppointmentStatus.cancelled)
        .toList()
      ..sort((a, b) {
        final byDate = a.date.compareTo(b.date);
        return byDate != 0 ? byDate : a.startTime.compareTo(b.startTime);
      });

    // Group by day.
    final days = <DateTime, List<Appointment>>{};
    for (final a in upcoming) {
      days.putIfAbsent(a.date, () => []).add(a);
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => vm.load(silent: true),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Text('My schedule',
                  style: text.headlineSmall?.copyWith(color: AppColors.deepRose, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              if (days.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Center(
                    child: Text('Nothing assigned to you yet',
                        style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                  ),
                ),
              for (final entry in days.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, top: 4),
                  child: Text(formatLongDate(entry.key),
                      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                ),
                for (final a in entry.value) ...[
                  StaffAppointmentCard(appointment: a, onTap: () => context.push('/staff/appointment/${a.id}')),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
