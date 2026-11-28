import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/status_chip.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';
import '../widgets/request_card.dart';

/// Owner appointments: request queue + a simple day calendar.
class OwnerAppointmentsScreen extends StatefulWidget {
  const OwnerAppointmentsScreen({super.key});

  @override
  State<OwnerAppointmentsScreen> createState() => _OwnerAppointmentsScreenState();
}

class _OwnerAppointmentsScreenState extends State<OwnerAppointmentsScreen> {
  bool _showRequests = true;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selected = DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<AppointmentsViewModel>();
    final pending = vm.pendingRequests;
    // The calendar strip shows today plus the next 6 days.
    final days = List.generate(7, (i) => _start.add(Duration(days: i)));
    final dayList = vm.onDate(_selected).where((a) => a.status != AppointmentStatus.rejected).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Text('Appointments',
                  style: text.headlineSmall?.copyWith(
                      color: AppColors.deepRose, fontWeight: FontWeight.w600)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.paleRose,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _Tab(label: 'Requests (${pending.length})', selected: _showRequests, onTap: () => setState(() => _showRequests = true)),
                    _Tab(label: 'Calendar', selected: !_showRequests, onTap: () => setState(() => _showRequests = false)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: _showRequests
                  ? (pending.isEmpty
                      ? Center(
                          child: Text('No pending requests',
                              style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                          itemCount: pending.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (context, i) => RequestCard(
                            appointment: pending[i],
                            onTap: () => context.push('/owner/appointment/${pending[i].id}'),
                          ),
                        ))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 84,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: days.length,
                            separatorBuilder: (_, _) => const SizedBox(width: 8),
                            itemBuilder: (context, i) {
                              final d = days[i];
                              final on = d == _selected;
                              final count = vm.onDate(d).where((a) => a.status != AppointmentStatus.rejected).length;
                              return GestureDetector(
                                onTap: () => setState(() => _selected = d),
                                child: Container(
                                  width: 54,
                                  decoration: BoxDecoration(
                                    color: on ? AppColors.rose : AppColors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: on ? null : Border.all(color: AppColors.border),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(DateFormat('EEE').format(d),
                                          style: text.labelSmall?.copyWith(
                                              color: on ? Colors.white : AppColors.muted)),
                                      Text(DateFormat('d').format(d),
                                          style: text.titleMedium?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: on ? Colors.white : AppColors.charcoal)),
                                      const SizedBox(height: 2),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          for (var k = 0; k < count.clamp(0, 3); k++)
                                            Container(
                                              width: 4,
                                              height: 4,
                                              margin: const EdgeInsets.symmetric(horizontal: 1),
                                              decoration: BoxDecoration(
                                                color: on ? Colors.white : AppColors.rose,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                          child: Text(
                            '${DateFormat('EEE, d MMM').format(_selected)} · ${dayList.length} appointment${dayList.length == 1 ? '' : 's'}',
                            style: text.bodySmall?.copyWith(
                                color: AppColors.muted, fontWeight: FontWeight.w500),
                          ),
                        ),
                        Expanded(
                          child: dayList.isEmpty
                              ? Center(
                                  child: Text('Nothing booked for this day',
                                      style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                                  itemCount: dayList.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                                  itemBuilder: (context, i) {
                                    final a = dayList[i];
                                    return AppCard(
                                      radius: 16,
                                      onTap: () => context.push('/owner/appointment/${a.id}'),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(
                                            width: 60,
                                            child: Text(a.time,
                                                style: text.labelMedium?.copyWith(
                                                    color: AppColors.deepRose,
                                                    fontWeight: FontWeight.w600)),
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(a.customerName,
                                                          style: text.titleSmall?.copyWith(
                                                              fontWeight: FontWeight.w600)),
                                                    ),
                                                  ],
                                                ),
                                                Text(a.servicesSummary,
                                                    style: text.bodySmall
                                                        ?.copyWith(color: AppColors.muted)),
                                                const SizedBox(height: 6),
                                                StatusChip.forStatus(a.status),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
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

  DateTime get _start {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _Tab({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? AppColors.deepRose : AppColors.muted,
                ),
          ),
        ),
      ),
    );
  }
}
