import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../data/appointments_repository.dart';
import '../models/appointment.dart';
import '../viewmodels/appointments_view_model.dart';

void _say(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// Customer asks to cancel. A pending request is simply withdrawn; a confirmed appointment
/// becomes a "cancellation requested" that the owner must approve (inside the owner's time limit).
Future<void> confirmCancellation(BuildContext context, Appointment a) async {
  final isPending = a.status == AppointmentStatus.pending;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(isPending ? 'Withdraw this request?' : 'Request cancellation?'),
      content: Text(isPending
          ? 'Your request will be cancelled.'
          : 'The salon must approve your cancellation request. You will be notified of the decision.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep booking')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(isPending ? 'Withdraw' : 'Send request', style: const TextStyle(color: AppColors.danger)),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;
  final error = await context.read<AppointmentsViewModel>().requestCancellation(a.id);
  if (!context.mounted) return;
  _say(context, error ?? (isPending ? 'Request withdrawn' : 'Cancellation request sent to the salon'));
}

/// Customer picks a new date and time; the owner must approve it.
Future<void> showRescheduleSheet(BuildContext context, Appointment a) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _RescheduleSheet(appointment: a),
  );
}

class _RescheduleSheet extends StatefulWidget {
  final Appointment appointment;
  const _RescheduleSheet({required this.appointment});

  @override
  State<_RescheduleSheet> createState() => _RescheduleSheetState();
}

class _RescheduleSheetState extends State<_RescheduleSheet> {
  final _repo = AppointmentsRepository();
  DateTime? _date;
  String? _time;
  List<SlotOption> _slots = [];
  bool _loading = false;
  bool _sending = false;
  String? _error;

  List<DateTime> get _dates {
    final t = DateTime.now();
    return List.generate(7, (i) => DateTime(t.year, t.month, t.day).add(Duration(days: i + 1)));
  }

  Future<void> _pickDate(DateTime d) async {
    setState(() {
      _date = d;
      _time = null;
      _loading = true;
      _error = null;
    });
    try {
      final slots = await _repo.availableSlots(d, widget.appointment.totalMinutes,
          excludeAppointmentId: widget.appointment.id);
      if (mounted) setState(() => _slots = slots);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final vm = context.read<AppointmentsViewModel>();
    final error = await vm.requestReschedule(widget.appointment.id, _date!, _time!);
    if (!mounted) return;
    setState(() => _sending = false);
    Navigator.pop(context);
    _say(context, error ?? 'Reschedule request sent. The salon will confirm the new time.');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose a new time',
                style: text.titleLarge?.copyWith(color: AppColors.deepRose, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Currently ${formatShortDate(widget.appointment.date)} · ${widget.appointment.time}. '
                'The salon must approve the change.',
                style: text.bodySmall?.copyWith(color: AppColors.muted)),
            const SizedBox(height: 16),
            SizedBox(
              height: 70,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _dates.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final d = _dates[i];
                  final on = _date == d;
                  return GestureDetector(
                    onTap: () => _pickDate(d),
                    child: Container(
                      width: 54,
                      decoration: BoxDecoration(
                        color: on ? AppColors.rose : AppColors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: on ? null : Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(DateFormat('EEE').format(d),
                              style: text.labelSmall?.copyWith(color: on ? Colors.white : AppColors.muted)),
                          Text(DateFormat('d').format(d),
                              style: text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600, color: on ? Colors.white : AppColors.charcoal)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
            else if (_error != null)
              Text(_error!, style: text.bodySmall?.copyWith(color: AppColors.danger))
            else if (_date != null)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in _slots)
                    ChoiceChip(
                      label: Text(s.label),
                      selected: _time == s.time24,
                      showCheckmark: false,
                      onSelected: s.isAvailable ? (_) => setState(() => _time = s.time24) : null,
                      selectedColor: AppColors.rose,
                      labelStyle: text.labelMedium?.copyWith(
                        color: _time == s.time24 ? Colors.white : AppColors.charcoal,
                        decoration: s.isAvailable ? null : TextDecoration.lineThrough,
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 20),
            AppButton(
              label: 'Send request',
              loading: _sending,
              onPressed: (_date != null && _time != null) ? _send : null,
            ),
          ],
        ),
      ),
    );
  }
}
