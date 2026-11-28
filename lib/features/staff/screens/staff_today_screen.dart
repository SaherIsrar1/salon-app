import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';
import '../../auth/viewmodels/auth_view_model.dart';
import '../../chat/viewmodels/chat_view_model.dart';
import '../../notifications/viewmodels/notifications_view_model.dart';
import '../widgets/staff_appointment_card.dart';

/// Staff home: today's schedule (only the appointments the owner assigned to this person).
class StaffTodayScreen extends StatelessWidget {
  const StaffTodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<AppointmentsViewModel>();
    final auth = context.watch<AuthViewModel>();
    final unread = context.watch<NotificationsViewModel>().unreadCount;
    final today = vm
        .onDate(DateTime.now())
        .where((a) => a.status != AppointmentStatus.rejected && a.status != AppointmentStatus.cancelled)
        .toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => vm.load(silent: true),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hello, ${auth.name.split(' ').first}',
                            style: text.bodySmall?.copyWith(color: AppColors.muted)),
                        Text("Today's schedule",
                            style: text.titleLarge?.copyWith(
                                color: AppColors.deepRose, fontWeight: FontWeight.w600)),
                        Text(formatLongDate(DateTime.now()),
                            style: text.labelSmall?.copyWith(color: AppColors.muted)),
                      ],
                    ),
                  ),
                  RoundIconButton(
                    badge: context.select<ChatViewModel, int>((c) => c.unreadTotal),
                    icon: Icons.chat_bubble_outline,
                    iconColor: AppColors.deepRose,
                    onTap: () => context.push('/staff/chat'),
                  ),
                  const SizedBox(width: 10),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      RoundIconButton(
                        icon: Icons.notifications_none,
                        iconColor: AppColors.deepRose,
                        onTap: () => context.push('/staff/notifications'),
                      ),
                      if (unread > 0)
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: AppColors.rose,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (vm.isLoading && today.isEmpty)
                const Padding(padding: EdgeInsets.only(top: 60), child: Center(child: CircularProgressIndicator()))
              else if (today.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 60),
                  child: Column(
                    children: [
                      const Icon(Icons.event_available_outlined, size: 44, color: AppColors.border),
                      const SizedBox(height: 10),
                      Text(vm.error ?? 'No appointments assigned to you today',
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                    ],
                  ),
                )
              else
                for (final a in today) ...[
                  StaffAppointmentCard(appointment: a, onTap: () => context.push('/staff/appointment/${a.id}')),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ),
    );
  }
}
