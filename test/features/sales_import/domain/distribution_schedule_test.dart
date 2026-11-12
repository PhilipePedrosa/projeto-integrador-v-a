import 'package:conecta/features/sales_import/domain/distribution_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the next distribution is the next Monday at 9h of Brasília (RN50)', () {
    expect(
      nextDistribution(DateTime.utc(2026, 10, 14, 15)),
      DateTime.utc(2026, 10, 19, 12),
    );
  });

  test('a Monday before 9h has its distribution on the same day', () {
    expect(
      nextDistribution(DateTime.utc(2026, 10, 19, 11, 59)),
      DateTime.utc(2026, 10, 19, 12),
    );
  });

  test('a Monday from 9h on waits for the next week', () {
    expect(
      nextDistribution(DateTime.utc(2026, 10, 19, 12)),
      DateTime.utc(2026, 10, 26, 12),
    );
  });

  test('a Sunday night in Brasília is still the day before Monday', () {
    expect(
      nextDistribution(DateTime.utc(2026, 10, 19, 2)),
      DateTime.utc(2026, 10, 19, 12),
    );
  });

  test('shows an instant in the clock of Brasília', () {
    expect(
      brasiliaClock(DateTime.utc(2026, 10, 19, 12)),
      DateTime.utc(2026, 10, 19, 9),
    );
  });
}
