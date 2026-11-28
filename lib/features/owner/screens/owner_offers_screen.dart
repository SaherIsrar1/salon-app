import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/status_chip.dart';
import '../../deals/models/offer.dart';
import '../../deals/viewmodels/offers_view_model.dart';
import '../../deals/widgets/offer_widgets.dart';

/// Owner offers: start from a template or create a custom offer, then manage every offer
/// (edit, hide / show, delete), grouped as Active, Scheduled and Expired / hidden.
class OwnerOffersScreen extends StatefulWidget {
  const OwnerOffersScreen({super.key});

  @override
  State<OwnerOffersScreen> createState() => _OwnerOffersScreenState();
}

class _OwnerOffersScreenState extends State<OwnerOffersScreen> {
  int _tab = 0; // 0 active, 1 scheduled, 2 expired / hidden

  bool _inTab(Offer o) {
    switch (_tab) {
      case 0:
        return o.status == OfferStatus.active;
      case 1:
        return o.status == OfferStatus.scheduled;
      default:
        return o.status == OfferStatus.expired || o.status == OfferStatus.hidden;
    }
  }

  Future<void> _menu(String action, Offer o) async {
    final vm = context.read<OffersViewModel>();
    if (action == 'edit') {
      context.push('/owner/offer/${o.id}');
      return;
    }
    String? error;
    if (action == 'toggle') {
      error = await vm.setActive(o, !o.isActive);
    } else if (action == 'delete') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete this offer?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
            ),
          ],
        ),
      );
      if (ok != true) return;
      error = await vm.remove(o);
    }
    if (!mounted) return;
    if (error != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<OffersViewModel>();
    const tabs = ['Active', 'Scheduled', 'Expired / hidden'];
    final list = vm.offers.where(_inTab).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Text('Offers',
                style: text.headlineSmall?.copyWith(color: AppColors.deepRose, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            Text('Start from a template', style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: OfferTemplate.all.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => ActionChip(
                  label: Text(OfferTemplate.all[i].name),
                  avatar: const Icon(Icons.auto_awesome_outlined, size: 16, color: AppColors.rose),
                  backgroundColor: AppColors.paleRose,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  onPressed: () => context.push(
                      '/owner/offer/new?template=${Uri.encodeQueryComponent(OfferTemplate.all[i].name)}'),
                ),
              ),
            ),
            const SizedBox(height: 14),
            AppButton(
              label: 'Create custom offer',
              icon: Icons.add,
              onPressed: () => context.push('/owner/offer/new'),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: AppColors.paleRose, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _tab = i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _tab == i ? Colors.white : Colors.transparent,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Text(
                            tabs[i],
                            style: text.labelMedium?.copyWith(
                              fontWeight: _tab == i ? FontWeight.w600 : FontWeight.w500,
                              color: _tab == i ? AppColors.deepRose : AppColors.muted,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (vm.isLoading && list.isEmpty)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
            else if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No ${tabs[_tab].toLowerCase()} offers yet',
                      style: text.bodyMedium?.copyWith(color: AppColors.muted)),
                ),
              )
            else
              for (final o in list) ...[
                OfferTile(
                  offer: o,
                  onTap: () => context.push('/owner/offer/${o.id}'),
                  trailing: Column(
                    children: [
                      PopupMenuButton<String>(
                        onSelected: (a) => _menu(a, o),
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'toggle', child: Text(o.isActive ? 'Hide' : 'Publish')),
                          const PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                      if (o.status == OfferStatus.hidden)
                        const StatusChip(label: 'Hidden', color: AppColors.muted)
                      else if (o.status == OfferStatus.expired)
                        const StatusChip(label: 'Expired', color: AppColors.danger),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}
