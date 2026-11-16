import 'package:conecta/features/sales_import/domain/check_weekly_import.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/sales_import_fakes.dart';

void main() {
  final wednesday = DateTime.utc(2026, 11, 25, 15);
  final previousWeek = ImportWeek(
    start: DateTime(2026, 11, 16),
    end: DateTime(2026, 11, 22),
  );
  final currentWeek = ImportWeek(
    start: DateTime(2026, 11, 23),
    end: DateTime(2026, 11, 29),
  );
  final nextMonday = DateTime.utc(2026, 11, 30, 12);

  late FakeSalesImportRepository repository;
  late FakeImportReminder reminder;

  Future<ImportWeek?> check({Set<ImportWeek> imported = const {}}) {
    repository = FakeSalesImportRepository(importedWeeks: {...imported});
    reminder = FakeImportReminder();

    return CheckWeeklyImport(repository, reminder).execute(wednesday);
  }

  test('notifies and reports the previous week without sales imported '
      '(HU27 criterion 1)', () async {
    final missing = await check();

    expect(missing, previousWeek);
    expect(reminder.shown, [previousWeek]);
  });

  test('neither notifies nor reports a week already imported '
      '(HU27 criterion 2)', () async {
    final missing = await check(imported: {previousWeek});

    expect(missing, isNull);
    expect(reminder.shown, isEmpty);
  });

  test('schedules the notification for the next Monday at 9h while the '
      'current week has no sales imported (RN51)', () async {
    await check(imported: {previousWeek});

    expect(reminder.scheduled, [(currentWeek, nextMonday)]);
    expect(reminder.cancellations, 0);
  });

  test('cancels the notification of the next Monday once the current week '
      'is imported', () async {
    await check(imported: {previousWeek, currentWeek});

    expect(reminder.scheduled, isEmpty);
    expect(reminder.cancellations, 1);
  });
}
