import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../wellness/models/wellness_tip.dart';
import '../../wellness/viewmodels/wellness_view_model.dart';

/// Owner: add, edit, hide and delete the tips shown in the Beauty & Wellness Corner.
class OwnerWellnessScreen extends StatelessWidget {
  const OwnerWellnessScreen({super.key});

  Future<void> _edit(BuildContext context, WellnessTip? existing) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final body = TextEditingController(text: existing?.body ?? '');
    var category = existing?.category ?? TipCategory.skincare;
    final formKey = GlobalKey<FormState>();
    final vm = context.read<WellnessViewModel>();

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'New tip' : 'Edit tip'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<TipCategory>(
                    initialValue: category,
                    items: [for (final c in TipCategory.values) DropdownMenuItem(value: c, child: Text(c.label))],
                    onChanged: (v) => setState(() => category = v ?? category),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: body,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Tip'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, 'delete'),
                child: const Text('Delete', style: TextStyle(color: AppColors.danger)),
              ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(ctx, 'save');
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    final tip = WellnessTip(
      id: existing?.id ?? '',
      category: category,
      title: title.text.trim(),
      body: body.text.trim(),
      isActive: existing?.isActive ?? true,
    );
    title.dispose();
    body.dispose();
    if (action == null || !context.mounted) return;
    final error = action == 'delete' ? await vm.remove(existing!.id) : await vm.save(tip);
    if (!context.mounted) return;
    if (error != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final vm = context.watch<WellnessViewModel>();

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Wellness tips'),
      ),
      body: Column(
        children: [
          Expanded(
            child: vm.isLoading && vm.tips.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    itemCount: vm.tips.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final t = vm.tips[i];
                      return Opacity(
                        opacity: t.isActive ? 1 : 0.6,
                        child: AppCard(
                          radius: 16,
                          onTap: () => _edit(context, t),
                          child: Row(
                            children: [
                              Icon(t.category.icon, color: AppColors.rose),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(t.title, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                                    Text(t.category.label, style: text.labelSmall?.copyWith(color: AppColors.muted)),
                                  ],
                                ),
                              ),
                              Switch(
                                value: t.isActive,
                                activeThumbColor: Colors.white,
                                activeTrackColor: AppColors.rose,
                                onChanged: (v) async {
                                  final error = await vm.save(t.copyWith(isActive: v));
                                  if (error != null && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SafeArea(
              top: false,
              child: AppButton(label: 'Add a tip', icon: Icons.add, onPressed: () => _edit(context, null)),
            ),
          ),
        ],
      ),
    );
  }
}
