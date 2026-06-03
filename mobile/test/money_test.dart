import 'package:flutter_test/flutter_test.dart';
import 'package:ticker/utils/money.dart';

void main() {
  group('money formatting', () {
    test('formatCents renders dollars and cents', () {
      expect(formatCents(0), '\$0.00');
      expect(formatCents(1234), '\$12.34');
      expect(formatCents(1000000), '\$10,000.00');
    });

    test('formatPercent adds a sign', () {
      expect(formatPercent(0.0123), '+1.23%');
      expect(formatPercent(-0.05), '-5.00%');
      expect(formatPercent(0), '0.00%');
    });

    test('formatSignedCents prefixes gains with +', () {
      expect(formatSignedCents(150), '+\$1.50');
      expect(formatSignedCents(-150), '-\$1.50');
    });
  });
}
