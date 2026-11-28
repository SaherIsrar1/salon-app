import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';

/// Basic reports: booking counts, popular services, quoted value vs cash received.
class OwnerReportsScreen extends StatelessWidget {
  const OwnerReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final all = context.watch<AppointmentsViewModel>().all;

    int count(AppointmentStatus s) => all.where((a) => a.status == s).length;
    final received = all.where((a) => a.isPaid).fold<int>(0, (s, a) => s + a.totalPrice);
    final quoted = all
        .where((a) => a.status == AppointmentStatus.confirmed || a.status == AppointmentStatus.completed)
        .fold<int>(0, (s, a) => s + a.totalPrice);

    // Count how often each service was booked.
    final popularity = <String, int>{};
    for (final a in all) {
      for (final s in a.services) {
        popularity[s.name] = (popularity[s.name] ?? 0) + 1;
      }
    }
    final ranked = popularity.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = ranked.isEmpty ? 1 : ranked.first.value;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Reports'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Row(
            children: [
              Expanded(child: _Stat(label: 'Total bookings', value: '${all.length}')),
              const SizedBox(width: 12),
              Expanded(child: _Stat(label: 'Completed', value: '${count(AppointmentStatus.completed)}')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _Stat(label: 'Pending', value: '${count(AppointmentStatus.pending)}')),
              const SizedBox(width: 12),
              Expanded(child: _Stat(label: 'Confirmed', value: '${count(AppointmentStatus.confirmed)}')),
            ],
          ),
          const SizedBox(height: 18),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Money',
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text('Quoted value (not yet paid)',
                          style: text.bodySmall?.copyWith(color: AppColors.muted)),
                    ),
                    Text(formatPkr(quoted),
                        style: text.bodySmall?.copyWith(fontWeight: FontWeight.w500)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text('Cash received',
                          style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
                    ),
                    Text(formatPkr(received),
                        style: text.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600, color: AppColors.success)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Popular services',
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          for (final e in ranked) ...[
            Row(
              children: [
                Expanded(child: Text(e.key, style: text.bodySmall)),
                Text('${e.value}', style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: e.value / top,
                minHeight: 8,
                backgroundColor: AppColors.paleRose,
                color: AppColors.rose,
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: text.headlineSmall?.copyWith(
                  color: AppColors.deepRose, fontWeight: FontWeight.w700)),
          Text(label, style: text.labelMedium?.copyWith(color: AppColors.muted)),
        ],
      ),
    );
  }
}
