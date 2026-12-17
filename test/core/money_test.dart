import 'package:brokercut/src/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseCents', () {
    test('reads common money formats', () {
      expect(parseCents(r'$1,250.00'), 125000);
      expect(parseCents('1250'), 125000);
      expect(parseCents('1250.5'), 125050);
      expect(parseCents(r'$ 2,100'), 210000);
      expect(parseCents('USD 980.25'), 98025);
    });

    test('handles negatives and accounting parentheses', () {
      expect(parseCents('-75.00'), -7500);
      expect(parseCents(r'($125.00)'), -12500);
    });

    test('returns null when there is no number', () {
      expect(parseCents(null), isNull);
      expect(parseCents(''), isNull);
      expect(parseCents('n/a'), isNull);
      expect(parseCents(r'$'), isNull);
    });

    test('keeps only the last decimal point', () {
      expect(parseCents('1.250.00'), 125000);
    });
  });

  test('formatting', () {
    expect(formatCents(125050), r'$1,250.50');
    expect(formatCentsWhole(125050), r'$1,251');
    expect(formatPercent(0.1834), '18.3%');
    expect(formatRatePerMile(245.4), r'$2.45/mi');
    expect(centsToInput(125000), '1250');
    expect(centsToInput(125050), '1250.50');
    expect(centsToInput(null), '');
  });
}
