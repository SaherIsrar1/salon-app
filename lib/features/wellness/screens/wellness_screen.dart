import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../models/wellness_tip.dart';
import '../viewmodels/wellness_view_model.dart';

/// Beauty & Wellness Corner: every tip, filtered by skincare / haircare / hygiene.
class WellnessScreen extends StatefulWidget {
  const WellnessScreen({super.key});

  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> {
  TipCategory? _filter; // null = all

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<WellnessViewModel>();
    final tips = vm.tips.where((t) => t.isActive && (_filter == null || t.category == _filter)).toList();

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Beauty & Wellness Corner'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip(context, 'All', _filter == null, () => setState(() => _filter = null)),
                for (final c in TipCategory.values) ...[
                  const SizedBox(width: 8),
                  _chip(context, c.label, _filter == c, () => setState(() => _filter = c)),
                ],
              ],
            ),
          ),
          Expanded(
            child: vm.isLoading && tips.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : tips.isEmpty
                    ? Center(child: Text(vm.error ?? 'No tips yet', style: text.bodyMedium?.copyWith(color: AppColors.muted)))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                        itemCount: tips.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final t = tips[i];
                          return AppCard(
                            radius: 16,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(color: AppColors.paleRose, shape: BoxShape.circle),
                                  child: Icon(t.category.icon, color: AppColors.rose, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(t.category.label,
                                          style: text.labelSmall?.copyWith(
                                              color: AppColors.deepRose, fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 2),
                                      Text(t.title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                      const SizedBox(height: 4),
                                      Text(t.body, style: text.bodySmall?.copyWith(color: AppColors.muted, height: 1.5)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String label, bool selected, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.rose,
      backgroundColor: AppColors.white,
      side: BorderSide(color: selected ? AppColors.rose : AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      labelStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: selected ? Colors.white : AppColors.charcoal,
            fontWeight: FontWeight.w500,
          ),
    );
  }
}
