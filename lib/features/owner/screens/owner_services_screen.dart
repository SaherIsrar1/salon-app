import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/photo_placeholder.dart';
import '../../services/viewmodels/services_view_model.dart';

/// Owner services list: show/hide with the switch, tap to edit, "Add" for a new one.
class OwnerServicesScreen extends StatelessWidget {
  const OwnerServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<ServicesViewModel>();
    final list = vm.all.where((s) => vm.category == 'All' || s.category == vm.category).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Services',
                        style: text.headlineSmall?.copyWith(
                            color: AppColors.deepRose, fontWeight: FontWeight.w600)),
                  ),
                  AppButton(
                    label: 'Add',
                    icon: Icons.add,
                    small: true,
                    onPressed: () => context.push('/owner/service/new'),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: ServicesViewModel.categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final c = ServicesViewModel.categories[i];
                  final selected = c == vm.category;
                  return ChoiceChip(
                    label: Text(c),
                    selected: selected,
                    showCheckmark: false,
                    onSelected: (_) => vm.selectCategory(c),
                    selectedColor: AppColors.rose,
                    backgroundColor: AppColors.white,
                    side: BorderSide(color: selected ? AppColors.rose : AppColors.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    labelStyle: text.labelLarge?.copyWith(
                      color: selected ? Colors.white : AppColors.charcoal,
                      fontWeight: FontWeight.w500,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final s = list[i];
                  return Opacity(
                    opacity: s.isActive ? 1 : 0.7,
                    child: AppCard(
                      radius: 16,
                      padding: const EdgeInsets.all(12),
                      onTap: () => context.push('/owner/service/${s.id}'),
                      child: Row(
                        children: [
                          PhotoPlaceholder(
                              width: 64, height: 64, radius: 12, seed: s.photoSeed, imageUrl: s.photoUrl),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.name,
                                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                Text('${formatDuration(s.durationMinutes)} · ${formatPkr(s.price)}',
                                    style: text.bodySmall?.copyWith(color: AppColors.muted)),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.paleRose,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(s.category,
                                      style: text.labelSmall?.copyWith(
                                          color: AppColors.deepRose, fontWeight: FontWeight.w500)),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              Switch(
                                value: s.isActive,
                                activeThumbColor: Colors.white,
                                activeTrackColor: AppColors.rose,
                                onChanged: (v) async {
                                  final error = await vm.setActive(s.id, v);
                                  if (error != null && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                                  }
                                },
                              ),
                              Text(s.isActive ? 'Active' : 'Hidden',
                                  style: text.labelSmall?.copyWith(color: AppColors.muted)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
