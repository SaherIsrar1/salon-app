import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../salon_settings/viewmodels/salon_settings_view_model.dart';

/// Help & contact: how to reach the salon, opening hours and answers to common questions.
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _days = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

  Future<void> _open(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        messenger.showSnackBar(const SnackBar(content: Text('Could not open that app.')));
      }
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not open that app.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = context.watch<SalonSettingsViewModel>().settings;
    final phone = (s.phone ?? '').trim();
    final whatsapp = (s.whatsapp ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    final email = (s.email ?? '').trim();
    final address = (s.address ?? '').trim();
    final closed = s.closedWeekdays.where((d) => d >= 0 && d <= 6).map((d) => _days[d]).join(', ');

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Help & contact'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text('${s.salonName} · ${s.branch}',
              style: text.titleMedium?.copyWith(color: AppColors.deepRose, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text('We are happy to help with bookings, deals and anything else.',
              style: text.bodySmall?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 16),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Row(
                  icon: Icons.call_outlined,
                  title: 'Call us',
                  subtitle: phone.isEmpty ? 'Number coming soon' : phone,
                  onTap: () => callSalon(context, phone),
                ),
                const Divider(height: 1),
                _Row(
                  icon: Icons.chat_outlined,
                  title: 'WhatsApp',
                  subtitle: whatsapp.isEmpty ? 'Not added yet' : '+$whatsapp',
                  onTap: whatsapp.isEmpty ? null : () => _open(context, Uri.parse('https://wa.me/$whatsapp')),
                ),
                const Divider(height: 1),
                _Row(
                  icon: Icons.chat_bubble_outline,
                  title: 'Chat with the salon',
                  subtitle: 'Message or send a voice note',
                  onTap: () => context.push('/chat'),
                ),
                const Divider(height: 1),
                _Row(
                  icon: Icons.mail_outline,
                  title: 'Email',
                  subtitle: email.isEmpty ? 'Not added yet' : email,
                  onTap: email.isEmpty ? null : () => _open(context, Uri(scheme: 'mailto', path: email)),
                ),
                const Divider(height: 1),
                _Row(
                  icon: Icons.location_on_outlined,
                  title: 'Visit us',
                  subtitle: address.isEmpty ? 'Address coming soon' : address,
                  onTap: address.isEmpty
                      ? null
                      : () => _open(context, Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': address})),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Opening hours', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text('${s.openTime} – ${s.closeTime}', style: text.bodyMedium),
                if (closed.isNotEmpty)
                  Text('Closed: $closed', style: text.bodySmall?.copyWith(color: AppColors.muted)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Common questions', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _Faq('How do I book?',
                    'Pick your services, choose a date and time, then send the request. The salon confirms it and you get a notification.'),
                const Divider(height: 1),
                _Faq('How do I use a deal?',
                    'Open Deals and tap "Book this deal". The deal\'s services are added for you at the deal price.'),
                const Divider(height: 1),
                _Faq('Can I cancel or change my time?',
                    'Yes. Open the booking in Bookings and choose cancel or reschedule. It must be at least ${s.cancelHours} hours before your time (${s.rescheduleHours} hours for rescheduling).'),
                const Divider(height: 1),
                _Faq('When do I pay?',
                    'You pay at the salon after your service. Your booking shows the price in advance.'),
                const Divider(height: 1),
                _Faq('How do I leave a review?',
                    'After your visit is completed, open Profile and tap "Write a review".'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  const _Row({required this.icon, required this.title, required this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  Text(subtitle, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                ],
              ),
            ),
            if (onTap != null) const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _Faq extends StatelessWidget {
  final String question;
  final String answer;
  const _Faq(this.question, this.answer);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text(question, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
        children: [Text(answer, style: text.bodySmall?.copyWith(color: AppColors.muted, height: 1.5))],
      ),
    );
  }
}
