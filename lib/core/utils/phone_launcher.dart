import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the phone's dialer with the salon's number (a normal phone call; no extra app needed).
/// Shows a short message if there is no number yet or the call cannot be started.
Future<void> callSalon(BuildContext context, String? phone) async {
  final messenger = ScaffoldMessenger.of(context);
  final number = (phone ?? '').replaceAll(RegExp(r'[^0-9+]'), '');
  if (number.isEmpty) {
    messenger.showSnackBar(const SnackBar(content: Text('The salon has not added a phone number yet.')));
    return;
  }
  try {
    final ok = await launchUrl(Uri(scheme: 'tel', path: number), mode: LaunchMode.externalApplication);
    if (!ok) messenger.showSnackBar(const SnackBar(content: Text('Could not open the phone app.')));
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text('Could not open the phone app.')));
  }
}
