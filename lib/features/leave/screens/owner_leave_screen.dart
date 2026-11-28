import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../models/leave_request.dart';
import '../viewmodels/leave_view_model.dart';

/// Owner: approve or reject staff leave. Approving takes that person off their appointments on those days.
class OwnerLeaveScreen extends StatelessWidget {
  const OwnerLeaveScreen({super.key});

  Future<void> _decide(BuildContext context, LeaveRequest l, bool approve) async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approve ? 'Approve leave?' : 'Reject leave?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${l.staffName}: ${l.range}'),
            if (approve)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Their pending and confirmed appointments on these days become unassigned.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
              ),
            const SizedBox(height: 10),
            TextField(
              controller: note,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Note for them (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Back')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(approve ? 'Approve' : 'Reject',
                style: TextStyle(color: approve ? AppColors.success : AppColors.danger)),
          ),
        ],
      ),
    );
    final noteText = note.text;
    note.dispose();
    if (ok != true || !context.mounted) return;
    final error = await context.read<LeaveViewModel>().decide(l.id, approve: approve, note: noteText);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(error ?? (approve ? 'Leave approved' : 'Leave rejected'))));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<LeaveViewModel>();
    // Pending first, then the rest by date.
    final list = [...vm.pending, ...vm.all.where((l) => l.status != LeaveStatus.pending)];

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Leave requests'),
      ),
      body: RefreshIndicator(
        onRefresh: vm.load,
        child: vm.isLoading && list.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : list.isEmpty
                ? ListView(children: [
                    Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(vm.error ?? 'No leave requests yet.',
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                    ),
                  ])
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final l = list[i];
                      return AppCard(
                        radius: 16,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(l.staffName.isEmpty ? 'Staff' : l.staffName,
                                      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                ),
                                Text(l.status.label,
                                    style: text.labelMedium?.copyWith(
                                        color: l.status.color, fontWeight: FontWeight.w600)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('${l.range} · ${l.days} day${l.days == 1 ? '' : 's'}', style: text.bodyMedium),
                            if (l.reason.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(l.reason, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                              ),
                            if (l.ownerNote.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text('Your note: ${l.ownerNote}', style: text.bodySmall),
                              ),
                            if (l.status == LeaveStatus.pending) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: AppButton(
                                      label: 'Reject',
                                      kind: AppButtonKind.danger,
                                      small: true,
                                      onPressed: () => _decide(context, l, false),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: AppButton(
                                      label: 'Approve',
                                      kind: AppButtonKind.success,
                                      small: true,
                                      onPressed: () => _decide(context, l, true),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
