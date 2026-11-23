import 'package:conecta/features/reports/domain/generate_activity_report.dart';
import 'package:conecta/features/reports/domain/report_format.dart';
import 'package:conecta/features/reports/presentation/activity_report_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/reports_fakes.dart';

void main() {
  late FakeReportsRepository repository;
  late FakeReportSharer sharer;

  ActivityReportCubit cubit() {
    repository = FakeReportsRepository();
    sharer = FakeReportSharer();

    return ActivityReportCubit(
      generateActivityReport: GenerateActivityReport(
        repository,
        FakeActivityReportRenderer(),
        sharer,
      ),
      now: () => DateTime(2026, 12, 1, 19),
    );
  }

  test('starts with the current month and the PDF', () {
    final report = cubit();

    expect(report.state.period.start, DateTime(2026, 12));
    expect(report.state.format, ReportFormat.pdf);
  });

  test('generates the report of the chosen period and format (HU36)', () async {
    final report = cubit()
      ..chooseStart(DateTime(2026, 11))
      ..chooseEnd(DateTime(2026, 11, 30))
      ..chooseFormat(ReportFormat.xlsx);
    final busy = <bool>[];
    final subscription = report.stream.listen(
      (state) => busy.add(state.isBusy),
    );

    await report.generate();
    await pumpEventQueue();
    await subscription.cancel();

    expect(
      sharer.files.single.name,
      'movimentacao-01-11-2026-a-30-11-2026.xlsx',
    );
    expect(busy, [true, false]);
  });

  test('tells that the period ends before it starts', () async {
    final report = cubit()..chooseEnd(DateTime(2026, 11, 20));

    await report.generate();

    expect(report.state.errorMessage, ActivityReportCubit.invalidPeriod);
    expect(sharer.files, isEmpty);
  });

  test('tells that the report could not be generated', () async {
    final report = cubit();
    repository.failure = Exception('offline');

    await report.generate();

    expect(report.state.errorMessage, ActivityReportCubit.generationFailed);
    expect(report.state.isBusy, isFalse);
  });
}
