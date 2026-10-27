import 'package:conecta/core/presentation/formats.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shows money with the decimal comma and two places (RN63)', () {
    expect(formatMoney(Decimal.parse('6.49')), r'R$ 6,49');
    expect(formatMoney(Decimal.parse('5')), r'R$ 5,00');
    expect(formatMoney(Decimal.parse('1234567.5')), r'R$ 1.234.567,50');
  });

  test('shows the hour with the letter h and drops zero minutes (RN61)', () {
    expect(formatTime(DateTime(2026, 10, 27, 9, 10)), '9h10');
    expect(formatTime(DateTime(2026, 10, 27, 14, 5)), '14h05');
    expect(formatTime(DateTime(2026, 10, 27, 9)), '9h');
  });

  test('shows the date as DD/MM/AAAA with the hour (RN62)', () {
    expect(formatDateTime(DateTime(2026, 3, 7, 19, 4)), '07/03/2026 às 19h04');
  });
}
