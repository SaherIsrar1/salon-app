import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../staff/viewmodels/staff_view_model.dart';

/// Owner: add staff (a person who has registered in the app), see them, remove them.
class OwnerStaffScreen extends StatelessWidget {
  const OwnerStaffScreen({super.key});

  Future<void> _addStaff(BuildContext context) async {
    final email = TextEditingController();
    final specialty = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add staff member'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('The person must first register in the app with their own email. '
                'Then enter that email here.'),
            const SizedBox(height: 14),
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Their email', prefixIcon: Icon(Icons.mail_outline)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: specialty,
              decoration: const InputDecoration(labelText: 'Role (e.g. Hair stylist)', prefixIcon: Icon(Icons.badge_outlined)),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
        ],
      ),
    );
    final emailText = email.text;
    final specialtyText = specialty.text;
    email.dispose();
    specialty.dispose();
    if (ok != true || !context.mounted) return;
    final error = await context.read<StaffViewModel>().add(emailText, specialtyText);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Staff member added')));
  }

  Future<void> _remove(BuildContext context, String id, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Remove $name?'),
        content: const Text('They go back to a normal customer account and lose their appointments here. '
            'Their upcoming appointments become unassigned.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final error = await context.read<StaffViewModel>().remove(id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Staff member removed')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<StaffViewModel>();

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Staff'),
      ),
      body: Column(
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: vm.load,
              child: vm.isLoading && vm.staff.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : vm.staff.isEmpty
                      ? ListView(children: [
                          Padding(
                            padding: const EdgeInsets.all(28),
                            child: Text(
                              vm.error ?? 'No staff yet. Add a person who has registered in the app, '
                                  'then assign them to appointments.',
                              textAlign: TextAlign.center,
                              style: text.bodyMedium?.copyWith(color: AppColors.muted, height: 1.5),
                            ),
                          ),
                        ])
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          itemCount: vm.staff.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final s = vm.staff[i];
                            return AppCard(
                              radius: 16,
                              child: Row(
                                children: [
                                  InitialsAvatar(name: s.name, size: 46, filled: true),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(s.name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                        if (s.specialty.isNotEmpty)
                                          Text(s.specialty,
                                              style: text.bodySmall?.copyWith(color: AppColors.deepRose)),
                                        Text(s.email, style: text.labelSmall?.copyWith(color: AppColors.muted)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: s.userId.isEmpty ? null : () => context.push('/owner/chat/${s.userId}'),
                                    icon: const Icon(Icons.chat_bubble_outline, color: AppColors.deepRose),
                                    tooltip: 'Chat',
                                  ),
                                  IconButton(
                                    onPressed: () => _remove(context, s.id, s.name),
                                    icon: const Icon(Icons.person_remove_outlined, color: AppColors.danger),
                                    tooltip: 'Remove',
                                  ),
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
              child: AppButton(label: 'Add staff member', icon: Icons.person_add_alt, onPressed: () => _addStaff(context)),
            ),
          ),
        ],
      ),
    );
  }
}
