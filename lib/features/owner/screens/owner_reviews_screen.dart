import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../reviews/viewmodels/reviews_view_model.dart';
import '../../reviews/widgets/review_widgets.dart';

/// Owner: every customer review, with photos, and a way to reply.
class OwnerReviewsScreen extends StatefulWidget {
  const OwnerReviewsScreen({super.key});

  @override
  State<OwnerReviewsScreen> createState() => _OwnerReviewsScreenState();
}

class _OwnerReviewsScreenState extends State<OwnerReviewsScreen> {
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final err = await context.read<ReviewsViewModel>().loadAll();
    if (mounted) {
      setState(() {
        _error = err;
        _loading = false;
      });
    }
  }

  Future<void> _reply(SalonReview r) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reply to review'),
        content: TextField(controller: c, maxLines: 3, maxLength: 500, decoration: const InputDecoration(hintText: 'Thank the customer or answer their feedback')),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send reply'))],
      ),
    );
    final text = c.text;
    c.dispose();
    if (ok != true || !mounted) return;
    final err = await context.read<ReviewsViewModel>().reply(r, text);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'Reply sent')));
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReviewsViewModel>();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: Padding(padding: const EdgeInsets.all(8), child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop())),
        title: const Text('Customer reviews'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: vm.allReviews.isEmpty
                  ? ListView(children: [SizedBox(height: 300, child: Center(child: Text(_error ?? 'No reviews yet', style: text.bodyMedium?.copyWith(color: AppColors.muted))))])
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      itemCount: vm.allReviews.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final r = vm.allReviews[i];
                        return AppCard(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: Text(r.customerName.isEmpty ? 'Customer' : r.customerName, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
                              Text(DateFormat('d MMM').format(r.createdAt), style: text.labelSmall?.copyWith(color: AppColors.muted)),
                            ]),
                            const SizedBox(height: 6),
                            ReviewBody(review: r),
                            if (r.ownerReply == null || r.ownerReply!.isEmpty)
                              Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: () => _reply(r), icon: const Icon(Icons.reply, size: 18), label: const Text('Reply'))),
                          ]),
                        );
                      },
                    ),
            ),
    );
  }
}
