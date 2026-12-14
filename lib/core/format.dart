import 'package:intl/intl.dart';

/// Formats a mosque wall-clock time, e.g. "04:45 AM".
String clockTime(DateTime t) => DateFormat('hh:mm a').format(t);

String shortTime(DateTime t) => DateFormat('h:mm a').format(t);

String dayDate(DateTime t) => DateFormat('EEE, d MMM').format(t);

String dateTimeLabel(DateTime t) => DateFormat("EEE, d MMM · h:mm a").format(t);

String countdown(Duration d) {
  if (d.isNegative) return 'now';
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  if (h == 0) return '${m}m';
  return '${h}h ${m}m';
}

String timeAgo(DateTime t, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(t);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return DateFormat('d MMM').format(t);
}

String money(double amount, String currency) => NumberFormat.compactCurrency(
  symbol: '$currency ',
  decimalDigits: amount >= 1000 ? 1 : 0,
).format(amount);
