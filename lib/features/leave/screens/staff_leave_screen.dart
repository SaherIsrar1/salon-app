import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../models/leave_request.dart';
import '../viewmodels/leave_view_model.dart';

/// Staff: apply for leave and follow the answers.
class StaffLeaveScreen extends StatelessWidget {
  const StaffLeaveScreen({super.key});

  Future<void> _apply(BuildContext context) async {
    final today = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Choose your leave days',
      saveText: 'Next',
    );
    if (range == null || !context.mounted) return;
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Leave: ${DateFormat('d MMM').format(range.start)} – ${DateFormat('d MMM').format(range.end)}'),
        content: TextField(
          controller: reason,
          maxLength: 500,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Reason (optional)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send request')),
        ],
      ),
    );
    final reasonText = reason.text;
    reason.dispose();
    if (ok != true || !context.mounted) return;
    final error = await context.read<LeaveViewModel>().request(range.start, range.end, reasonText);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Leave request sent to the owner')));
  }

  Future<void> _cancel(BuildContext context, LeaveRequest l) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this leave?'),
        content: Text('${l.range} will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel leave', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return;
    final error = await context.read<LeaveViewModel>().cancel(l.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Leave cancelled')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<LeaveViewModel>();

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('My leave'),
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: vm.load,
              child: vm.isLoading && vm.all.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : vm.all.isEmpty
                      ? ListView(children: [
                          Padding(
                            padding: const EdgeInsets.all(28),
                            child: Text(
                              vm.error ?? 'No leave requests yet.\nTap "Apply for leave" to ask the owner.',
                              textAlign: TextAlign.center,
                              style: text.bodyMedium?.copyWith(color: AppColors.muted, height: 1.5),
                            ),
                          ),
                        ])
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          itemCount: vm.all.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final l = vm.all[i];
                            return AppCard(
                              radius: 16,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text('${l.range} · ${l.days} day${l.days == 1 ? '' : 's'}',
                                            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: l.status.color.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(l.status.label,
                                            style: text.labelSmall?.copyWith(
                                                color: l.status.color, fontWeight: FontWeight.w600)),
                                      ),
                                    ],
                                  ),
                                  if (l.reason.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(l.reason, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                                  ],
                                  if (l.ownerNote.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text('Owner: ${l.ownerNote}', style: text.bodySmall),
                                  ],
                                  if (l.canCancel) ...[
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () => _cancel(context, l),
                                        child: const Text('Cancel', style: TextStyle(color: AppColors.danger)),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SafeArea(
              top: false,
              child: AppButton(
                label: 'Apply for leave',
                icon: Icons.beach_access_outlined,
                onPressed: () => _apply(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
