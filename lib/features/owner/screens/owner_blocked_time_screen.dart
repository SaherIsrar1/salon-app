import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../appointments/models/appointment.dart';
import '../../blocked_time/viewmodels/blocked_time_view_model.dart';

/// Owner: holidays and blocked time. Customers cannot book these days / hours.
class OwnerBlockedTimeScreen extends StatelessWidget {
  const OwnerBlockedTimeScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final vm = context.read<BlockedTimeViewModel>();
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: DateTime(now.year + 2),
      helpText: 'Choose the date',
    );
    if (date == null || !context.mounted) return;

    final allDay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(formatLongDate(date)),
        content: const Text('Block the whole day, or only some hours?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Some hours')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Whole day')),
        ],
      ),
    );
    if (allDay == null || !context.mounted) return;

    String? start;
    String? end;
    if (!allDay) {
      final s = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 13, minute: 0), helpText: 'From');
      if (s == null || !context.mounted) return;
      final e = await showTimePicker(context: context, initialTime: TimeOfDay(hour: s.hour + 1, minute: s.minute), helpText: 'Until');
      if (e == null || !context.mounted) return;
      String hhmm(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      if (e.hour * 60 + e.minute <= s.hour * 60 + s.minute) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('The end time must be after the start time.')));
        return;
      }
      start = hhmm(s);
      end = hhmm(e);
    }

    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reason (optional)'),
        content: TextField(controller: reasonController, decoration: const InputDecoration(hintText: 'e.g. Eid holiday, staff training')),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, reasonController.text), child: const Text('Save'))],
      ),
    );
    reasonController.dispose();
    if (reason == null || !context.mounted) return;

    final error = await vm.add(date, start: start, end: end, reason: reason);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Blocked. Customers can no longer book it.')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<BlockedTimeViewModel>();

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Holidays & blocked time'),
      ),
      body: Column(
        children: [
          Expanded(
            child: vm.isLoading && vm.slots.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : vm.slots.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Text(
                            vm.error ?? 'Nothing blocked. Add a holiday or a break and customers will not be able to book it.',
                            textAlign: TextAlign.center,
                            style: text.bodyMedium?.copyWith(color: AppColors.muted, height: 1.5),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        itemCount: vm.slots.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final s = vm.slots[i];
                          return AppCard(
                            radius: 16,
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  decoration: BoxDecoration(color: AppColors.paleRose, borderRadius: BorderRadius.circular(12)),
                                  child: Column(
                                    children: [
                                      Text(DateFormat('MMM').format(s.date).toUpperCase(),
                                          style: text.labelSmall?.copyWith(color: AppColors.rose, fontWeight: FontWeight.w600)),
                                      Text(DateFormat('dd').format(s.date),
                                          style: text.titleMedium?.copyWith(color: AppColors.deepRose, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(s.isAllDay ? 'Whole day' : '${displayTime(s.startTime!)} – ${displayTime(s.endTime!)}',
                                          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                      Text(s.reason.isEmpty ? formatLongDate(s.date) : s.reason,
                                          style: text.bodySmall?.copyWith(color: AppColors.muted)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    final error = await vm.remove(s.id);
                                    if (error != null && context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                                    }
                                  },
                                  icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SafeArea(
              top: false,
              child: AppButton(label: 'Block a day or time', icon: Icons.event_busy_outlined, onPressed: () => _add(context)),
            ),
          ),
        ],
      ),
    );
  }
}
