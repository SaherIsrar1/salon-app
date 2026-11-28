import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../viewmodels/notifications_view_model.dart';

/// List of notifications; unread ones are tinted and have a dot.
/// They are marked as read when you leave the screen, so you can still see which were new.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = context.read<NotificationsViewModel>();
    WidgetsBinding.instance.addPostFrameCallback((_) => _vm.load(silent: true));
  }

  @override
  void dispose() {
    _vm.markAllRead();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<NotificationsViewModel>();
    final items = vm.items;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Notifications'),
      ),
      body: vm.isLoading && items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? Center(
                  child: Text(vm.error ?? 'No notifications yet',
                      style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final n = items[i];
                    return AppCard(
                      radius: 16,
                      color: n.isUnread ? AppColors.paleRose : AppColors.white,
                      borderColor: n.isUnread ? null : AppColors.border,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.tint(n.color, 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(n.icon, color: n.color, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(n.title,
                                          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                    ),
                                    if (n.isUnread)
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: const BoxDecoration(
                                            color: AppColors.rose, shape: BoxShape.circle),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(n.body,
                                    style: text.bodySmall?.copyWith(color: AppColors.muted, height: 1.5)),
                                const SizedBox(height: 4),
                                Text(n.timeAgo, style: text.labelSmall?.copyWith(color: AppColors.muted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
