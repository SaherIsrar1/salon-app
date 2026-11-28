import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/confirm_sign_out.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';
import '../../auth/viewmodels/auth_view_model.dart';
import '../../reviews/viewmodels/reviews_view_model.dart';

/// Customer profile: details, review prompt, menu and sign out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notificationsOn = true;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final auth = context.watch<AuthViewModel>();
    final reviews = context.watch<ReviewsViewModel>();
    // Completed visits the customer has not reviewed yet (a customer only receives their own).
    final completed = context
        .watch<AppointmentsViewModel>()
        .all
        .where((a) => a.status == AppointmentStatus.completed && !reviews.hasReviewed(a.id))
        .toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text(
              'Profile',
              style: text.headlineSmall?.copyWith(
                color: AppColors.deepRose,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.paleRose,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.rose,
                    child: Text(
                      auth.initials,
                      style: text.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(auth.name,
                            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                        if (auth.phone.isNotEmpty)
                          Text(auth.phone,
                              style: text.bodySmall?.copyWith(color: AppColors.muted)),
                        Text(auth.email,
                            style: text.bodySmall?.copyWith(color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (completed.isNotEmpty) ...[
              const SizedBox(height: 16),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('How was your visit?',
                        style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      '${completed.last.servicesSummary} is completed. Share your experience.',
                      style: text.bodySmall?.copyWith(color: AppColors.muted, height: 1.5),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (var i = 0; i < 5; i++)
                          const Icon(Icons.star_border, color: AppColors.warning, size: 24),
                      ],
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      label: 'Write a review',
                      kind: AppButtonKind.secondary,
                      small: true,
                      onPressed: () => context.push('/review/${completed.last.id}'), // the most recent visit
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _MenuItem(
                    icon: Icons.calendar_month_outlined,
                    label: 'Booking history',
                    onTap: () => context.go('/bookings'),
                  ),
                  const Divider(),
                  _MenuItem(
                    icon: Icons.notifications_none,
                    label: 'Notifications',
                    onTap: () => context.push('/notifications'),
                    trailing: Switch(
                      value: _notificationsOn,
                      activeThumbColor: Colors.white,
                      activeTrackColor: AppColors.rose,
                      onChanged: (v) => setState(() => _notificationsOn = v),
                    ),
                  ),
                  const Divider(),
                  _MenuItem(
                    icon: Icons.chat_bubble_outline,
                    label: 'Chat with the salon',
                    onTap: () => context.push('/chat'),
                  ),
                  const Divider(),
                  _MenuItem(
                    icon: Icons.info_outline,
                    label: 'Help & contact',
                    onTap: () => context.push('/help'),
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

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;
  const _MenuItem({required this.icon, required this.label, this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
            trailing ?? const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
