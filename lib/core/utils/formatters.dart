import 'package:intl/intl.dart';

/// Small helpers that turn raw numbers/dates into text for the screens.

/// 4300 -> "PKR 4,300"
String formatPkr(num amount) => 'PKR ${NumberFormat('#,##0').format(amount)}';

/// 105 -> "1 h 45 min", 45 -> "45 min", 120 -> "2 hr"
String formatDuration(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m min';
  if (m == 0) return '$h hr';
  return '$h h $m min';
}

/// "Mon, 30 Nov 2026"
String formatLongDate(DateTime d) => DateFormat('EEE, d MMM yyyy').format(d);

/// "Mon, 30 Nov"
String formatShortDate(DateTime d) => DateFormat('EEE, d MMM').format(d);
