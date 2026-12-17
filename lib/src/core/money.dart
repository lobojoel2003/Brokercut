import 'package:intl/intl.dart';

/// Money is stored as whole cents to avoid floating point drift.
typedef Cents = int;

final NumberFormat _currency = NumberFormat.currency(
  locale: 'en_US',
  symbol: r'$',
  decimalDigits: 2,
);

final NumberFormat _currencyWhole = NumberFormat.currency(
  locale: 'en_US',
  symbol: r'$',
  decimalDigits: 0,
);

final NumberFormat _compact = NumberFormat.compactCurrency(
  locale: 'en_US',
  symbol: r'$',
  decimalDigits: 1,
);

/// Formats cents as `$1,234.56`.
String formatCents(Cents cents) => _currency.format(cents / 100);

/// Formats cents as `$1,235` (rounded to whole dollars).
String formatCentsWhole(Cents cents) => _currencyWhole.format(cents / 100);

/// Formats cents compactly, e.g. `$12.4K`.
String formatCentsCompact(Cents cents) {
  if (cents.abs() < 1000000) return formatCentsWhole(cents);
  return _compact.format(cents / 100);
}

/// Formats a ratio (0.183) as a percentage (`18.3%`).
String formatPercent(double ratio, {int decimals = 1}) =>
    '${(ratio * 100).toStringAsFixed(decimals)}%';

/// Formats a rate per mile in cents as `$2.45/mi`.
String formatRatePerMile(double centsPerMile) => '\$${(centsPerMile / 100).toStringAsFixed(2)}/mi';

final RegExp _moneyChars = RegExp(r'[^0-9.\-]');

/// Parses user or OCR input such as `$1,250.00`, `1250`, `1 250.5` into cents.
///
/// Returns null when the input holds no number.
Cents? parseCents(String? input) {
  if (input == null) return null;
  var text = input.trim();
  if (text.isEmpty) return null;
  // Accounting negatives: (125.00)
  var negative = false;
  if (text.startsWith('(') && text.endsWith(')')) {
    negative = true;
    text = text.substring(1, text.length - 1);
  }
  text = text.replaceAll(_moneyChars, '');
  if (text.isEmpty || text == '.' || text == '-') return null;
  if (text.startsWith('-')) {
    negative = !negative;
    text = text.substring(1);
  }
  // Keep only the last decimal point.
  final lastDot = text.lastIndexOf('.');
  if (lastDot != -1) {
    text = text.substring(0, lastDot).replaceAll('.', '') + text.substring(lastDot);
  }
  final value = double.tryParse(text);
  if (value == null) return null;
  final cents = (value * 100).round();
  return negative ? -cents : cents;
}

/// Renders cents for an editable text field: `1250.00` becomes `1250`,
/// `1250.5` stays `1250.50`.
String centsToInput(Cents? cents) {
  if (cents == null) return '';
  if (cents % 100 == 0) return (cents ~/ 100).toString();
  return (cents / 100).toStringAsFixed(2);
}
