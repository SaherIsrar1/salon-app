import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../viewmodels/appointments_view_model.dart';
import '../widgets/appointment_actions.dart';
import '../widgets/appointment_card.dart';

/// Customer "Bookings" tab: Upcoming / Past, with cancel and reschedule REQUESTS.
/// A customer only ever receives their own appointments (the database enforces it).
class MyAppointmentsScreen extends StatefulWidget {
  const MyAppointmentsScreen({super.key});

  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
  bool _showUpcoming = true;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<AppointmentsViewModel>();
    final list = _showUpcoming ? vm.upcoming : vm.past;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: Text(
                'My appointments',
                style: text.headlineSmall?.copyWith(
                  color: AppColors.deepRose,
                  fontWeight: FontWeight.w600,
                ),
              ),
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
                    _Tab(label: 'Upcoming', selected: _showUpcoming, onTap: () => setState(() => _showUpcoming = true)),
                    _Tab(label: 'Past', selected: !_showUpcoming, onTap: () => setState(() => _showUpcoming = false)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => vm.load(silent: true),
                child: vm.isLoading && list.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : vm.error != null && list.isEmpty
                        ? ListView(children: [
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(vm.error!, style: text.bodyMedium?.copyWith(color: AppColors.danger)),
                            ),
                          ])
                        : list.isEmpty
                            ? ListView(children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 80),
                                  child: Center(
                                    child: Text(
                                      _showUpcoming ? 'No upcoming appointments' : 'No past appointments',
                                      style: text.bodyMedium?.copyWith(color: AppColors.muted),
                                    ),
                                  ),
                                ),
                              ])
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                                itemCount: list.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 14),
                                itemBuilder: (context, i) {
                                  final a = list[i];
                                  return AppointmentCard(
                                    appointment: a,
                                    onTap: () => context.push('/appointment/${a.id}'),
                                    onReschedule: () => showRescheduleSheet(context, a),
                                    onCancel: () => confirmCancellation(context, a),
                                  );
                                },
                              ),
              ),
            ),
          ],
        ),
      ),
    );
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
