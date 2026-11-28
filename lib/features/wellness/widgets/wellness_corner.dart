import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/section_header.dart';
import '../models/wellness_tip.dart';
import '../viewmodels/wellness_view_model.dart';

/// Home section: today's skincare, haircare and hygiene tip.
class WellnessCorner extends StatelessWidget {
  const WellnessCorner({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<WellnessViewModel>();
    final tips = [for (final c in TipCategory.values) vm.tipOfTheDay(c)].whereType<WellnessTip>().toList();
    if (tips.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Beauty & Wellness Corner',
          actionLabel: 'All tips',
          onAction: () => context.push('/wellness'),
        ),
        const SizedBox(height: 4),
        Text("Today's tips from our team", style: text.bodySmall?.copyWith(color: AppColors.muted)),
        const SizedBox(height: 12),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: tips.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final t = tips[i];
              return SizedBox(
                width: 230,
                child: AppCard(
                  color: AppColors.paleRose,
                  borderColor: null,
                  onTap: () => context.push('/wellness'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                            child: Icon(t.category.icon, size: 18, color: AppColors.rose),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(t.category.label,
                                style: text.labelSmall?.copyWith(
                                    color: AppColors.deepRose, fontWeight: FontWeight.w600, letterSpacing: 0.4)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(t.title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Expanded(
                        child: Text(
                          t.body,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: AppColors.muted, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
