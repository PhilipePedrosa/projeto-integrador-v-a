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

  test('shows a real number with the decimal comma and two places (RN63)', () {
    expect(formatDecimal(Decimal.parse('1.5')), '1,50');
  });

  test('reads a real number with the comma or the dot and up to two places '
      '(RNF07)', () {
    expect(parseDecimal('6,49'), Decimal.parse('6.49'));
    expect(parseDecimal(' 6.5 '), Decimal.parse('6.5'));
    expect(parseDecimal('7'), Decimal.parse('7'));
    expect(parseDecimal('6,499'), isNull);
    expect(parseDecimal('seis'), isNull);
    expect(parseDecimal(''), isNull);
  });

  test('shows a date of the current year as DD/MM in the lists (RN62)', () {
    final now = DateTime(2026, 11, 10);

    expect(formatListDate(DateTime(2026, 1, 5, 9), now), '05/01');
    expect(formatListDate(DateTime(2025, 12, 28, 9), now), '28/12/2025');
  });

  test('shows a date alone as DD/MM/AAAA (RN62)', () {
    expect(formatDate(DateTime(2026, 3, 7, 19, 4)), '07/03/2026');
  });

  test('shows the day and the month alone as DD/MM', () {
    expect(formatDayMonth(DateTime(2026, 1, 5, 9)), '05/01');
    expect(formatDayMonth(DateTime(2025, 12, 28)), '28/12');
  });

  test(
    'shows the long date of the Perfil with the name of the month (RN62)',
    () {
      expect(formatLongDate(DateTime(2026, 9, 2)), '2 de setembro de 2026');
      expect(formatLongDate(DateTime(2026, 1, 15)), '15 de janeiro de 2026');
    },
  );

  test('shows the phone with the area code', () {
    expect(formatPhone('62999998888'), '(62) 99999-8888');
    expect(formatPhone('6233334444'), '(62) 3333-4444');
  });

  test('shows the postal code with the dash', () {
    expect(formatPostalCode('74000000'), '74000-000');
  });
}
