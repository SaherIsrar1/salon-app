import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/photo_placeholder.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../../core/widgets/section_header.dart';
import '../../appointments/models/appointment.dart';
import '../../chat/viewmodels/chat_view_model.dart';
import '../../deals/viewmodels/offers_view_model.dart';
import '../../gallery/widgets/gallery_strip.dart';
import '../../wellness/widgets/wellness_corner.dart';
import '../../notifications/viewmodels/notifications_view_model.dart';
import '../../salon_settings/viewmodels/salon_settings_view_model.dart';
import '../../deals/widgets/offer_widgets.dart';
import '../../services/viewmodels/services_view_model.dart';

/// Customer home: hero banner, categories, featured deals, popular services, contact.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final offers = context.watch<OffersViewModel>().offers;
    final services = context.watch<ServicesViewModel>().visible.take(2).toList();
    final salon = context.watch<SalonSettingsViewModel>().settings;
    final unread = context.watch<NotificationsViewModel>().unreadCount;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            // ---- header ----
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Assalam o Alaikum',
                          style: text.bodySmall?.copyWith(color: AppColors.muted)),
                      Text(
                        'Welcome to Moments',
                        style: text.titleLarge?.copyWith(
                          color: AppColors.deepRose,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                RoundIconButton(
                  badge: context.select<ChatViewModel, int>((c) => c.unreadTotal),
                  icon: Icons.chat_bubble_outline,
                  iconColor: AppColors.deepRose,
                  onTap: () => context.push('/chat'),
                ),
                const SizedBox(width: 10),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    RoundIconButton(
                      icon: Icons.notifications_none,
                      iconColor: AppColors.deepRose,
                      onTap: () => context.push('/notifications'),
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

            // ---- hero banner ----
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF87145B), Color(0xFFB7478C)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Glow with confidence',
                    style: text.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Hair, skin and bridal care in the heart of Pir Mahal.',
                    style: text.bodySmall?.copyWith(color: Colors.white, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => context.go('/services'),
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: const Text('Book Appointment'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.deepRose,
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // ---- categories ----
            SectionHeader(
              title: 'Browse by category',
              actionLabel: 'See all',
              onAction: () => context.go('/services'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _CategoryTile(icon: Icons.content_cut, label: 'Hair', onTap: () => _openCategory(context, 'Hair')),
                const SizedBox(width: 10),
                _CategoryTile(icon: Icons.auto_awesome_outlined, label: 'Skin', onTap: () => _openCategory(context, 'Skin')),
                const SizedBox(width: 10),
                _CategoryTile(icon: Icons.favorite_border, label: 'Makeup', onTap: () => _openCategory(context, 'Makeup')),
                const SizedBox(width: 10),
                _CategoryTile(icon: Icons.diamond_outlined, label: 'Bridal', onTap: () => _openCategory(context, 'Bridal')),
              ],
            ),
            const SizedBox(height: 24),

            // ---- deals ----
            SectionHeader(
              title: 'Featured deals',
              actionLabel: 'See all',
              onAction: () => context.go('/deals'),
            ),
            const SizedBox(height: 12),
            for (final offer in offers) ...[
              OfferTile(offer: offer, onTap: () => context.go('/deals')),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 12),

            // ---- popular services ----
            SectionHeader(
              title: 'Popular services',
              actionLabel: 'See all',
              onAction: () => context.go('/services'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < services.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: AppCard(
                      padding: EdgeInsets.zero,
                      radius: 16,
                      shadow: true,
                      onTap: () => context.push('/service/${services[i].id}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                            child: PhotoPlaceholder(
                              height: 110,
                              width: double.infinity,
                              radius: 0,
                              seed: services[i].photoSeed,
                              imageUrl: services[i].photoUrl,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  services[i].name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.schedule, size: 13, color: AppColors.muted),
                                    const SizedBox(width: 4),
                                    Text(
                                      formatDuration(services[i].durationMinutes),
                                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatPkr(services[i].price),
                                  style: text.bodyMedium?.copyWith(
                                    color: AppColors.deepRose,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),

            // ---- gallery (hidden until the owner adds photos) ----
            const GalleryStrip(),
            const SizedBox(height: 24),

            // ---- Beauty & Wellness Corner ----
            const WellnessCorner(),
            const SizedBox(height: 24),

            // ---- contact ----
            // Address, hours and phone are placeholders until the owner confirms them.
            AppCard(
              color: AppColors.softNeutral,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Visit Moments Salon',
                    style: text.titleMedium?.copyWith(
                      color: AppColors.deepRose,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if ((salon.description ?? '').isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(salon.description!, style: text.bodySmall?.copyWith(color: AppColors.muted, height: 1.5)),
                  ],
                  const SizedBox(height: 12),
                  // Real details from the salon_settings table (the owner fills them in).
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    text: (salon.address ?? '').isNotEmpty ? salon.address! : '${salon.branch}, Pakistan',
                  ),
                  const SizedBox(height: 10),
                  _InfoRow(
                    icon: Icons.schedule,
                    text: 'Open ${displayTime(salon.openTime)} – ${displayTime(salon.closeTime)}',
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => callSalon(context, salon.phone),
                    child: _InfoRow(
                      icon: Icons.phone_outlined,
                      text: (salon.phone ?? '').isNotEmpty ? 'Call ${salon.phone}' : 'Phone number coming soon',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCategory(BuildContext context, String category) {
    context.read<ServicesViewModel>().selectCategory(category);
    context.go('/services');
  }
}

class _CategoryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _CategoryTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(0, 14, 0, 12),
          decoration: BoxDecoration(
            color: AppColors.paleRose,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(icon, color: AppColors.rose, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.deepRose,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.rose),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
      ],
    );
  }
}
