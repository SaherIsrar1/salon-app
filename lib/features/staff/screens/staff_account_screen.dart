import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/confirm_sign_out.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';
import '../../auth/viewmodels/auth_view_model.dart';
import '../../chat/viewmodels/chat_view_model.dart';
import '../../leave/models/leave_request.dart';
import '../../leave/viewmodels/leave_view_model.dart';
import '../../salon_settings/viewmodels/salon_settings_view_model.dart';

/// Staff account tab: who you are, notifications and sign out.
class StaffAccountScreen extends StatelessWidget {
  const StaffAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final auth = context.watch<AuthViewModel>();
    final leave = context.watch<LeaveViewModel>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final mine = context.watch<AppointmentsViewModel>().all;
    final doneThisMonth = mine
        .where((a) => a.status == AppointmentStatus.completed && a.date.year == now.year && a.date.month == now.month)
        .length;
    final upcoming = mine
        .where((a) => !a.date.isBefore(today) &&
            (a.status == AppointmentStatus.confirmed || a.status == AppointmentStatus.pending))
        .length;
    final leaveDays = leave.all
        .where((l) => l.status == LeaveStatus.approved && l.end.year == now.year)
        .fold<int>(0, (sum, l) => sum + l.days);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text('Account',
                style: text.headlineSmall?.copyWith(color: AppColors.deepRose, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.paleRose, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.rose,
                    child: Text(auth.initials,
                        style: text.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(auth.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                        Text(auth.email, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                        const SizedBox(height: 4),
                        Text('Staff · Moments Salon', style: text.labelSmall?.copyWith(color: AppColors.deepRose)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _Stat(value: '$doneThisMonth', label: 'Done this month')),
                const SizedBox(width: 12),
                Expanded(child: _Stat(value: '$upcoming', label: 'Upcoming')),
                const SizedBox(width: 12),
                Expanded(child: _Stat(value: '$leaveDays', label: 'Leave days (approved)')),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _Link(
                    icon: Icons.beach_access_outlined,
                    label: 'My leave',
                    badge: leave.pending.length,
                    onTap: () => context.push('/staff/leave'),
                  ),
                  const Divider(height: 1),
                  _Link(
                    icon: Icons.chat_bubble_outline,
                    label: 'Chat with the owner',
                    badge: context.select<ChatViewModel, int>((c) => c.unreadTotal),
                    badgeLabel: '',
                    onTap: () => context.push('/staff/chat'),
                  ),
                  const Divider(height: 1),
                  _Link(
                    icon: Icons.notifications_none,
                    label: 'Notifications',
                    onTap: () => context.push('/staff/notifications'),
                  ),
                  const Divider(height: 1),
                  _Link(
                    icon: Icons.call_outlined,
                    label: 'Call the salon',
                    onTap: () => callSalon(context, context.read<SalonSettingsViewModel>().settings.phone),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => confirmSignOut(context),
              icon: const Icon(Icons.logout, size: 18),
              label: const Text('Sign out'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(color: AppColors.paleRose, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          Text(value, style: text.titleLarge?.copyWith(color: AppColors.deepRose, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: text.labelSmall?.copyWith(color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _Link extends StatelessWidget {
  final IconData icon;
  final String label;
  final int badge;
  final String badgeLabel; // text after the number, e.g. "pending"
  final VoidCallback onTap;
  const _Link({required this.icon, required this.label, required this.onTap, this.badge = 0, this.badgeLabel = ' pending'});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.deepRose),
            const SizedBox(width: 12),
            Expanded(child: Text(label)),
            if (badge > 0)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: AppColors.warning, borderRadius: BorderRadius.circular(10)),
                child: Text('$badge$badgeLabel',
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
