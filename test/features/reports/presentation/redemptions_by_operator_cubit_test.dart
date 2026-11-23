import 'package:conecta/features/reports/domain/count_redemptions_by_operator.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:conecta/features/reports/presentation/redemptions_by_operator_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/reports_fakes.dart';

void main() {
  late FakeReportsRepository repository;

  RedemptionsByOperatorCubit cubit() {
    repository = FakeReportsRepository();

    return RedemptionsByOperatorCubit(
      countRedemptionsByOperator: CountRedemptionsByOperator(repository),
      now: () => DateTime(2026, 12, 1, 19),
    );
  }

  test('starts with the current month and its counts', () async {
    final report = cubit();

    await report.load();

    expect(report.state.period.start, DateTime(2026, 12));
    expect(report.state.counts, sampleCounts);
  });

  test('reads again when the period changes (HU35 criterion 1)', () async {
    final report = cubit();
    await report.load();

    await report.chooseStart(DateTime(2026, 11));

    expect(
      repository.periods.last,
      ReportPeriod(start: DateTime(2026, 11), end: DateTime(2026, 12)),
    );

    await report.chooseEnd(DateTime(2026, 11, 30));

    expect(repository.periods.last.end, DateTime(2026, 11, 30));
  });

  test('tells that the period ends before it starts', () async {
    final report = cubit();
    await report.load();

    await report.chooseEnd(DateTime(2026, 11, 20));

    expect(report.state.errorMessage, RedemptionsByOperatorCubit.invalidPeriod);
    expect(repository.periods, hasLength(1));
  });

  test('keeps an empty list when no operator redeemed', () async {
    final report = cubit();
    repository.counts = [];

    await report.load();

    expect(report.state.counts, isEmpty);
  });

  test('keeps the last counts when the server does not answer', () async {
    final report = cubit();
    await report.load();
    repository.failure = Exception('offline');

    await report.chooseStart(DateTime(2026, 11));

    expect(report.state.period.start, DateTime(2026, 11));
    expect(report.state.counts, sampleCounts);
    expect(report.state.errorMessage, RedemptionsByOperatorCubit.loadFailed);
  });
}
