import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/status_chip.dart';
import '../../appointments/viewmodels/appointments_view_model.dart';

/// Shown after the request is submitted.
class BookingSuccessScreen extends StatelessWidget {
  final String appointmentId;
  const BookingSuccessScreen({super.key, required this.appointmentId});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final appointment = context.watch<AppointmentsViewModel>().byId(appointmentId);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: const BoxDecoration(color: AppColors.paleRose, shape: BoxShape.circle),
                child: Center(
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(color: AppColors.rose, shape: BoxShape.circle),
                    child: const Icon(Icons.check, color: Colors.white, size: 42),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Request sent!',
                style: text.headlineSmall?.copyWith(
                  color: AppColors.deepRose,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'The salon will review your request and let you know soon.',
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: AppColors.muted, height: 1.5),
              ),
              const SizedBox(height: 20),
              if (appointment != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.softNeutral,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      StatusChip.forStatus(appointment.status),
                      const SizedBox(height: 10),
                      Text(
                        '${formatShortDate(appointment.date)} · ${appointment.time}',
                        style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${appointment.services.length} services · ${formatPkr(appointment.totalPrice)}',
                        style: text.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Ref: ${appointment.reference}',
                        style: text.labelSmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 28),
              AppButton(label: 'View my appointments', onPressed: () => context.go('/bookings')),
              const SizedBox(height: 12),
              AppButton(
                label: 'Back to home',
                kind: AppButtonKind.secondary,
                onPressed: () => context.go('/home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
