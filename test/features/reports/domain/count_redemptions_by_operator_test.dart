import 'package:conecta/features/reports/domain/count_redemptions_by_operator.dart';
import 'package:conecta/features/reports/domain/report_errors.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/reports_fakes.dart';

void main() {
  test('counts the redemptions of each operator in the period (HU35 '
      'criterion 1)', () async {
    final repository = FakeReportsRepository();
    final period = ReportPeriod(
      start: DateTime(2026, 11),
      end: DateTime(2026, 11, 30),
    );

    final counts = await CountRedemptionsByOperator(repository).execute(period);

    expect(counts, sampleCounts);
    expect(repository.periods, [period]);
  });

  test('refuses a period that ends before it starts', () async {
    final repository = FakeReportsRepository();

    await expectLater(
      CountRedemptionsByOperator(repository).execute(
        ReportPeriod(start: DateTime(2026, 11, 30), end: DateTime(2026, 11)),
      ),
      throwsA(isA<InvalidPeriod>()),
    );
    expect(repository.periods, isEmpty);
  });

  test('starts with the current month until today', () {
    final period = ReportPeriod.currentMonth(DateTime(2026, 12, 1, 19, 30));

    expect(period.start, DateTime(2026, 12));
    expect(period.end, DateTime(2026, 12));
  });

  test('accepts a period of a single day', () {
    expect(
      ReportPeriod(start: DateTime(2026, 12), end: DateTime(2026, 12)).isValid,
      isTrue,
    );
  });
}
