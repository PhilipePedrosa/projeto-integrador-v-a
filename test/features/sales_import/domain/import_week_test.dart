import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the week before a Monday runs from the previous Monday to Sunday '
      '(RN51)', () {
    final week = ImportWeek.before(DateTime.utc(2026, 11, 23, 12));

    expect(week.start, DateTime(2026, 11, 16));
    expect(week.end, DateTime(2026, 11, 22));
  });

  test('a Sunday night in Brasília still belongs to its own week', () {
    expect(
      ImportWeek.before(DateTime.utc(2026, 11, 23, 2, 30)),
      ImportWeek(start: DateTime(2026, 11, 9), end: DateTime(2026, 11, 15)),
    );
  });

  test('a Monday soon after midnight in Brasília starts a new week', () {
    expect(
      ImportWeek.before(DateTime.utc(2026, 11, 23, 3, 30)),
      ImportWeek(start: DateTime(2026, 11, 16), end: DateTime(2026, 11, 22)),
    );
  });

  test('a week crosses the turn of the year', () {
    expect(
      ImportWeek.before(DateTime.utc(2027, 1, 6, 15)),
      ImportWeek(start: DateTime(2026, 12, 28), end: DateTime(2027, 1, 3)),
    );
  });

  test('two weeks with the same days are equal', () {
    final week = ImportWeek(
      start: DateTime(2026, 11, 16),
      end: DateTime(2026, 11, 22),
    );

    expect(
      week,
      ImportWeek(start: DateTime(2026, 11, 16), end: DateTime(2026, 11, 22)),
    );
    expect(
      week.hashCode,
      ImportWeek(
        start: DateTime(2026, 11, 16),
        end: DateTime(2026, 11, 22),
      ).hashCode,
    );
    expect(
      week,
      isNot(
        ImportWeek(start: DateTime(2026, 11, 16), end: DateTime(2026, 11, 23)),
      ),
    );
  });
}
