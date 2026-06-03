import 'package:intl/intl.dart';

/// Money is integer cents everywhere; format only at display time.
final _usd = NumberFormat.currency(locale: 'en_US', symbol: '\$');

String formatCents(num cents) => _usd.format(cents / 100.0);

String formatPercent(double fraction, {int digits = 2}) {
  final sign = fraction > 0 ? '+' : '';
  return '$sign${(fraction * 100).toStringAsFixed(digits)}%';
}

String formatSignedCents(num cents) {
  final sign = cents > 0 ? '+' : '';
  return '$sign${formatCents(cents)}';
}
