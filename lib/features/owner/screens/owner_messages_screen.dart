import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/initials_avatar.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../chat/viewmodels/chat_view_model.dart';

/// The owner's inbox: one row per customer who has written, newest first.
/// It refreshes live when a new message arrives.
class OwnerMessagesScreen extends StatefulWidget {
  const OwnerMessagesScreen({super.key});

  @override
  State<OwnerMessagesScreen> createState() => _OwnerMessagesScreenState();
}

class _OwnerMessagesScreenState extends State<OwnerMessagesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ChatViewModel>().loadInbox());
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final chat = context.watch<ChatViewModel>();
    final inbox = chat.inbox;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Messages'),
      ),
      body: RefreshIndicator(
        onRefresh: () => chat.loadInbox(silent: true),
        child: chat.isLoading && inbox.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : inbox.isEmpty
                ? ListView(children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 80),
                      child: Center(
                        child: Text(chat.error ?? 'No conversations yet',
                            style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                      ),
                    ),
                  ])
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    itemCount: inbox.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final c = inbox[i];
                      return AppCard(
                        radius: 16,
                        onTap: () => context.push('/owner/chat/${c.customerId}'),
                        child: Row(
                          children: [
                            InitialsAvatar(name: c.customerName, size: 46),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.isStaff ? '${c.customerName} · Staff' : c.customerName,
                                      style: text.titleSmall?.copyWith(
                                          fontWeight: c.unread > 0 ? FontWeight.w700 : FontWeight.w500)),
                                  Text(
                                    c.lastMessage,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodySmall?.copyWith(
                                        color: c.unread > 0 ? AppColors.charcoal : AppColors.muted),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(c.time, style: text.labelSmall?.copyWith(color: AppColors.muted)),
                                if (c.unread > 0) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.rose,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text('${c.unread}',
                                        style: text.labelSmall?.copyWith(
                                            color: Colors.white, fontWeight: FontWeight.w600)),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
