import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/photo_picker.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../appointments/models/appointment.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';
import '../viewmodels/reviews_view_model.dart';

/// Rating + written review. Only reachable for COMPLETED appointments.
class WriteReviewScreen extends StatefulWidget {
  final String appointmentId;
  const WriteReviewScreen({super.key, required this.appointmentId});

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  int _rating = 4;
  bool _sending = false;
  PickedPhoto? _photo;
  final _controller = TextEditingController();

  static const _labels = ['', 'Poor', 'Fair', 'Good', 'Very good', 'Excellent'];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final a = context.watch<AppointmentsViewModel>().byId(widget.appointmentId);

    if (a == null || a.status != AppointmentStatus.completed) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('You can review only completed appointments.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Write a review'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.paleRose,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.content_cut, color: AppColors.deepRose),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(a.servicesSummary,
                                style: text.titleSmall?.copyWith(
                                    color: AppColors.deepRose, fontWeight: FontWeight.w600)),
                            Text('Completed · ${formatLongDate(a.date)}',
                                style: text.labelSmall?.copyWith(color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Text('Rate your experience',
                      style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        onPressed: () => setState(() => _rating = i),
                        iconSize: 40,
                        icon: Icon(
                          i <= _rating ? Icons.star : Icons.star_border,
                          color: AppColors.warning,
                        ),
                      ),
                  ],
                ),
                Center(
                  child: Text(_labels[_rating],
                      style: text.bodySmall?.copyWith(color: AppColors.muted)),
                ),
                const SizedBox(height: 20),
                Text('Your review', style: text.labelLarge),
                const SizedBox(height: 6),
                TextField(
                  controller: _controller,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    hintText: 'Tell others what you liked about your visit…',
                  ),
                ),
                const SizedBox(height: 14),
                if (_photo != null)
                  Stack(children: [
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(_photo!.bytes, height: 160, width: double.infinity, fit: BoxFit.cover)),
                    Positioned(right: 6, top: 6, child: RoundIconButton(icon: Icons.close, onTap: () => setState(() => _photo = null))),
                  ])
                else
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final p = await pickPhoto();
                        if (p != null) setState(() => _photo = p);
                      } on PhotoPickException catch (e) {
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
                      }
                    },
                    icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: const Text('Add a photo (optional)'),
                  ),
                const SizedBox(height: 14),
                Text(
                  'You can review because this appointment was marked Completed by the salon. '
                  'One review per appointment.',
                  style: text.labelSmall?.copyWith(color: AppColors.muted, height: 1.6),
                ),
              ],
            ),
          ),
          BottomActionBar(
            child: AppButton(
              label: 'Submit review',
              loading: _sending,
              onPressed: () async {
                setState(() => _sending = true);
                final error = await context
                    .read<ReviewsViewModel>()
                    .submit(widget.appointmentId, _rating, _controller.text, photo: _photo);
                if (!context.mounted) return;
                setState(() => _sending = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(error ?? 'Thank you for your review!')),
                );
                if (error == null) context.pop();
              },
            ),
          ),
        ],
      ),
    );
  }
}
