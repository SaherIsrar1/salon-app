import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../viewmodels/reviews_view_model.dart';

/// A review photo from the private bucket (fetches a short-lived link first).
class ReviewPhoto extends StatelessWidget {
  final String path;
  final double height;
  const ReviewPhoto({super.key, required this.path, this.height = 160});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: context.read<ReviewsViewModel>().photoUrl(path),
      builder: (context, snap) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: height,
            width: double.infinity,
            child: snap.hasData
                ? Image.network(snap.data!, fit: BoxFit.cover, errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.paleRose, child: Icon(Icons.broken_image_outlined)))
                : const ColoredBox(color: AppColors.paleRose),
          ),
        );
      },
    );
  }
}

/// Stars, comment, photo and the owner's reply for one review.
class ReviewBody extends StatelessWidget {
  final SalonReview review;
  const ReviewBody({super.key, required this.review});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [for (var i = 1; i <= 5; i++) Icon(i <= review.rating ? Icons.star : Icons.star_border, size: 18, color: AppColors.warning)]),
      if (review.comment.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(review.comment, style: text.bodyMedium?.copyWith(height: 1.5))),
      if (review.photoPath != null) Padding(padding: const EdgeInsets.only(top: 10), child: ReviewPhoto(path: review.photoPath!)),
      if (review.ownerReply != null && review.ownerReply!.isNotEmpty)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppColors.paleRose, borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Reply from Moments Salon', style: text.labelSmall?.copyWith(color: AppColors.deepRose, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(review.ownerReply!, style: text.bodyMedium?.copyWith(height: 1.5)),
          ]),
        ),
    ]);
  }
}
