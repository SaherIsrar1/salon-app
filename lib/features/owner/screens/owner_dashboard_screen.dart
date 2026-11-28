import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../../core/widgets/section_header.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';
import '../../chat/viewmodels/chat_view_model.dart';
import '../../deals/viewmodels/offers_view_model.dart';
import '../widgets/request_card.dart';

/// Owner home: key numbers, cash summary and the newest requests.
class OwnerDashboardScreen extends StatelessWidget {
  const OwnerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<AppointmentsViewModel>();
    final offers = context.watch<OffersViewModel>().offers;

    final pending = vm.pendingRequests;
    final today = vm.onDate(DateTime.now()).length;
    final upcoming = vm.all.where((a) => a.status == AppointmentStatus.confirmed).length;
    final received = vm.all.where((a) => a.isPaid).fold<int>(0, (s, a) => s + a.totalPrice);
    final quoted = vm.all
        .where((a) => a.status == AppointmentStatus.confirmed || a.status == AppointmentStatus.completed)
        .fold<int>(0, (s, a) => s + a.totalPrice);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Good morning',
                          style: text.bodySmall?.copyWith(color: AppColors.muted)),
                      Text('Moments Salon',
                          style: text.titleLarge?.copyWith(
                              color: AppColors.deepRose, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                RoundIconButton(
                  badge: context.select<ChatViewModel, int>((c) => c.unreadTotal),
                  icon: Icons.chat_bubble_outline,
                  iconColor: AppColors.deepRose,
                  onTap: () => context.push('/owner/messages'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: _Kpi(icon: Icons.schedule, value: '${pending.length}', label: 'Pending requests', highlight: true)),
                const SizedBox(width: 12),
                Expanded(child: _Kpi(icon: Icons.today_outlined, value: '$today', label: 'Today')),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _Kpi(icon: Icons.event_available_outlined, value: '$upcoming', label: 'Upcoming')),
                const SizedBox(width: 12),
                Expanded(child: _Kpi(icon: Icons.local_offer_outlined, value: '${offers.length}', label: 'Active offers')),
              ],
            ),
            const SizedBox(height: 16),
            // Cash received and quoted value are kept apart on purpose (proposal FR-O14).
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.deepRose,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Cash received',
                            style: text.labelSmall?.copyWith(color: Colors.white)),
                        Text(formatPkr(received),
                            style: text.titleLarge?.copyWith(
                                color: Colors.white, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Quoted value',
                          style: text.labelSmall?.copyWith(color: Colors.white)),
                      Text(formatPkr(quoted),
                          style: text.titleSmall?.copyWith(color: Colors.white)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(
              title: 'New requests',
              actionLabel: 'View all',
              onAction: () => context.go('/owner/appointments'),
            ),
            const SizedBox(height: 12),
            if (pending.isEmpty)
              Text('No pending requests. You are all caught up.',
                  style: text.bodySmall?.copyWith(color: AppColors.muted)),
            for (final a in pending.take(3)) ...[
              RequestCard(appointment: a, onTap: () => context.push('/owner/appointment/${a.id}')),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final bool highlight;
  const _Kpi({required this.icon, required this.value, required this.label, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fg = highlight ? Colors.white : AppColors.deepRose;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlight ? AppColors.rose : AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: highlight ? null : Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: highlight ? Colors.white : AppColors.paleRose,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 17, color: highlight ? AppColors.rose : AppColors.deepRose),
          ),
          const SizedBox(height: 8),
          Text(value, style: text.headlineMedium?.copyWith(color: fg, fontWeight: FontWeight.w700)),
          Text(label,
              style: text.labelMedium?.copyWith(color: highlight ? Colors.white : AppColors.muted)),
        ],
      ),
    );
  }
}
