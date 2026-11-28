import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/bottom_action_bar.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../viewmodels/booking_view_model.dart';
import '../widgets/booking_stepper.dart';

/// Step 2 of booking: choose a date and an available time slot.
class BookingDateTimeScreen extends StatefulWidget {
  const BookingDateTimeScreen({super.key});

  @override
  State<BookingDateTimeScreen> createState() => _BookingDateTimeScreenState();
}

class _BookingDateTimeScreenState extends State<BookingDateTimeScreen> {
  @override
  void initState() {
    super.initState();
    // If the customer comes back to this step, refresh the free times.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<BookingViewModel>().loadSlots();
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final booking = context.watch<BookingViewModel>();

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Book appointment'),
      ),
      body: Column(
        children: [
          const BookingStepper(step: 2),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              children: [
                // summary of chosen services
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.paleRose,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Selected services',
                          style: text.labelSmall?.copyWith(color: AppColors.muted)),
                      const SizedBox(height: 2),
                      Text(
                        booking.selected.map((s) => s.name).join(' + '),
                        style: text.titleSmall?.copyWith(
                          color: AppColors.deepRose,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatDuration(booking.totalMinutes)} · ${formatPkr(booking.totalPrice)}',
                        style: text.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                      if (booking.offer != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Deal applied: ${booking.offer!.title} (you save ${formatPkr(booking.discount)})',
                            style: text.labelSmall?.copyWith(
                                color: AppColors.success, fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Choose a date',
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: booking.availableDates.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final d = booking.availableDates[i];
                      final selected = booking.date == d;
                      return GestureDetector(
                        onTap: () => booking.selectDate(d),   // asks the database for the free times
                        child: Container(
                          width: 54,
                          decoration: BoxDecoration(
                            color: selected ? AppColors.rose : AppColors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: selected ? null : Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                DateFormat('EEE').format(d),
                                style: text.labelSmall?.copyWith(
                                  color: selected ? Colors.white : AppColors.muted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('d').format(d),
                                style: text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: selected ? Colors.white : AppColors.charcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  booking.date == null
                      ? 'Available times'
                      : 'Available times · ${formatShortDate(booking.date!)}',
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                if (booking.date == null)
                  Text('Pick a date first to see the times.',
                      style: text.bodySmall?.copyWith(color: AppColors.muted))
                else if (booking.loadingSlots)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (booking.slotsError != null)
                  Text(booking.slotsError!, style: text.bodySmall?.copyWith(color: AppColors.danger))
                else if (booking.slots.isEmpty)
                  Text('The salon has no times on this day.',
                      style: text.bodySmall?.copyWith(color: AppColors.muted))
                else
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.6,
                    children: [
                      for (final slot in booking.slots)
                        _TimeSlot(
                          label: slot.label,
                          selected: booking.selectedTime == slot.time24,
                          unavailable: !slot.isAvailable,
                          onTap: () => booking.selectTime(slot.time24),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          BottomActionBar(
            child: AppButton(
              label: 'Continue',
              onPressed: booking.canContinueFromTime ? () => context.push('/booking/review') : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeSlot extends StatelessWidget {
  final String label;
  final bool selected;
  final bool unavailable;
  final VoidCallback onTap;

  const _TimeSlot({
    required this.label,
    required this.selected,
    required this.unavailable,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: unavailable ? null : onTap,
      child: Opacity(
        opacity: unavailable ? 0.5 : 1,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppColors.rose
                : unavailable
                    ? AppColors.softNeutral
                    : AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: selected ? null : Border.all(color: AppColors.border),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: selected ? Colors.white : AppColors.charcoal,
                  decoration: unavailable ? TextDecoration.lineThrough : null,
                ),
          ),
        ),
      ),
    );
  }
}
