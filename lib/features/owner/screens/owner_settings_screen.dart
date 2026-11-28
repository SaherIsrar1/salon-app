import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../appointments/models/appointment.dart';
import '../../salon_settings/models/salon_settings.dart';
import '../../salon_settings/viewmodels/salon_settings_view_model.dart';

/// Salon settings: contact details, opening hours, closed days and the cancel/reschedule
/// limits. Saved to the `salon_settings` table; only the owner can change them.
class OwnerSettingsScreen extends StatefulWidget {
  const OwnerSettingsScreen({super.key});

  @override
  State<OwnerSettingsScreen> createState() => _OwnerSettingsScreenState();
}

class _OwnerSettingsScreenState extends State<OwnerSettingsScreen> {
  late final TextEditingController _description;
  late final TextEditingController _address;
  late final TextEditingController _phone;
  late final TextEditingController _whatsapp;
  late final TextEditingController _email;
  late String _open;
  late String _close;
  late Set<int> _closedDays;
  late int _cancelHours;
  late int _rescheduleHours;
  late SalonSettings _base;
  bool _saving = false;

  static const _days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']; // 0 = Sunday, matches the database

  @override
  void initState() {
    super.initState();
    _base = context.read<SalonSettingsViewModel>().settings;
    _description = TextEditingController(text: _base.description ?? '');
    _address = TextEditingController(text: _base.address ?? '');
    _phone = TextEditingController(text: _base.phone ?? '');
    _whatsapp = TextEditingController(text: _base.whatsapp ?? '');
    _email = TextEditingController(text: _base.email ?? '');
    _open = _base.openTime;
    _close = _base.closeTime;
    _closedDays = {..._base.closedWeekdays};
    _cancelHours = _base.cancelHours;
    _rescheduleHours = _base.rescheduleHours;
  }

  @override
  void dispose() {
    _description.dispose();
    _address.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool isOpen) async {
    final current = minutesOfDay(isOpen ? _open : _close);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    final value = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() => isOpen ? _open = value : _close = value);
  }

  Future<void> _save() async {
    if (minutesOfDay(_close) <= minutesOfDay(_open)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Closing time must be after opening time.')));
      return;
    }
    String? clean(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    setState(() => _saving = true);
    final error = await context.read<SalonSettingsViewModel>().save(
          SalonSettings(
            salonName: _base.salonName,
            branch: _base.branch,
            description: clean(_description),
            address: clean(_address),
            phone: clean(_phone),
            whatsapp: clean(_whatsapp),
            email: clean(_email),
            openTime: _open,
            closeTime: _close,
            closedWeekdays: _closedDays.toList()..sort(),
            cancelHours: _cancelHours,
            rescheduleHours: _rescheduleHours,
          ),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? 'Settings saved')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    Widget title(String t) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 10),
          child: Text(t, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        );

    Widget stepper(String label, int value, ValueChanged<int> onChanged) => Row(
          children: [
            Expanded(child: Text(label, style: text.bodySmall)),
            IconButton(
              onPressed: value > 0 ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove_circle_outline),
              color: AppColors.rose,
            ),
            Text('$value h', style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
            IconButton(
              onPressed: () => onChanged(value + 1),
              icon: const Icon(Icons.add_circle_outline),
              color: AppColors.rose,
            ),
          ],
        );

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: RoundIconButton(icon: Icons.arrow_back, onTap: () => context.pop()),
        ),
        title: const Text('Salon settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          title('${_base.salonName} · ${_base.branch} branch'),
          TextField(
            controller: _description,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'About the salon (shown to customers)',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _address,
            decoration: const InputDecoration(labelText: 'Street address', prefixIcon: Icon(Icons.location_on_outlined)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone number', prefixIcon: Icon(Icons.phone_outlined)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _whatsapp,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'WhatsApp number', prefixIcon: Icon(Icons.chat_outlined)),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
          ),
          title('Opening hours'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _pickTime(true),
                        child: Text('Opens ${displayTime(_open)}'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _pickTime(false),
                        child: Text('Closes ${displayTime(_close)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Closed on', style: text.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var d = 0; d < 7; d++)
                      FilterChip(
                        label: Text(_days[d]),
                        selected: _closedDays.contains(d),
                        showCheckmark: false,
                        selectedColor: AppColors.tint(AppColors.danger, 0.2),
                        onSelected: (on) => setState(() => on ? _closedDays.add(d) : _closedDays.remove(d)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          title('Booking policy'),
          AppCard(
            child: Column(
              children: [
                stepper('Cancel up to (hours before)', _cancelHours, (v) => setState(() => _cancelHours = v)),
                stepper('Reschedule up to (hours before)', _rescheduleHours,
                    (v) => setState(() => _rescheduleHours = v)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppButton(label: 'Save settings', loading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}
