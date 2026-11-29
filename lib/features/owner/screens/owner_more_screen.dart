import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/utils/confirm_sign_out.dart';
import '../../chat/viewmodels/chat_view_model.dart';
import '../../leave/viewmodels/leave_view_model.dart';

/// Owner "More" tab: links to Customers, Messages, Reports and Salon settings.
class OwnerMoreScreen extends StatelessWidget {
  const OwnerMoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text('More',
                style: text.headlineSmall?.copyWith(
                    color: AppColors.deepRose, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _Item(icon: Icons.people_outline, label: 'Customers', onTap: () => context.push('/owner/customers')),
                  const Divider(),
                  _Item(icon: Icons.badge_outlined, label: 'Staff', onTap: () => context.push('/owner/staff')),
                  const Divider(),
                  _Item(
                    icon: Icons.beach_access_outlined,
                    label: 'Staff leave',
                    badge: context.watch<LeaveViewModel>().pending.length,
                    onTap: () => context.push('/owner/leave'),
                  ),
                  const Divider(),
                  _Item(icon: Icons.chat_bubble_outline, label: 'Messages', badge: context.select<ChatViewModel, int>((c) => c.unreadTotal), onTap: () => context.push('/owner/messages')),
                  const Divider(),
                  _Item(icon: Icons.star_outline, label: 'Customer reviews', onTap: () => context.push('/owner/reviews')),
                  const Divider(),
                  _Item(icon: Icons.bar_chart, label: 'Reports', onTap: () => context.push('/owner/reports')),
                  const Divider(),
                  _Item(icon: Icons.spa_outlined, label: 'Wellness tips', onTap: () => context.push('/owner/wellness')),
                  const Divider(),
                  _Item(icon: Icons.photo_library_outlined, label: 'Gallery', onTap: () => context.push('/owner/gallery')),
                  const Divider(),
                  _Item(icon: Icons.event_busy_outlined, label: 'Holidays & blocked time', onTap: () => context.push('/owner/blocked')),
                  const Divider(),
                  _Item(icon: Icons.settings_outlined, label: 'Salon settings', onTap: () => context.push('/owner/settings')),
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

class _Item extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;
  const _Item({required this.icon, required this.label, required this.onTap, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(color: AppColors.paleRose, shape: BoxShape.circle),
              child: Icon(icon, size: 18, color: AppColors.deepRose),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            ),
            if (badge > 0)
              Container(
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: AppColors.rose, borderRadius: BorderRadius.circular(10)),
                child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
