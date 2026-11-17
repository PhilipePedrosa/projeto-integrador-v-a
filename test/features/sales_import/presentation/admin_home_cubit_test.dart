import 'package:conecta/features/sales_import/domain/check_weekly_import.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:conecta/features/sales_import/presentation/admin_home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/sales_import_fakes.dart';

void main() {
  final monday = DateTime.utc(2026, 11, 23, 12);
  final previousWeek = ImportWeek(
    start: DateTime(2026, 11, 16),
    end: DateTime(2026, 11, 22),
  );

  late FakeSalesImportRepository repository;
  late FakeImportReminder reminder;

  AdminHomeCubit cubit({Exception? checkFailure}) {
    repository = FakeSalesImportRepository(checkFailure: checkFailure);
    reminder = FakeImportReminder();

    return AdminHomeCubit(
      checkWeeklyImport: CheckWeeklyImport(repository, reminder),
      now: () => monday,
    );
  }

  test('starts without the warning', () {
    expect(cubit().state.missingWeek, isNull);
  });

  test('reports the week without sales imported (HU27 criterion 1)', () async {
    final home = cubit();

    await home.load();

    expect(home.state.missingWeek, previousWeek);
    expect(reminder.shown, [previousWeek]);
  });

  test(
    'hides the warning once the week is imported (HU27 criterion 2)',
    () async {
      final home = cubit();

      await home.load();
      repository.importedWeeks.add(previousWeek);
      await home.load();

      expect(home.state.missingWeek, isNull);
    },
  );

  test('keeps the page without the warning when the check fails', () async {
    final home = cubit(checkFailure: Exception('offline'));

    await home.load();

    expect(home.state.missingWeek, isNull);
    expect(reminder.shown, isEmpty);
  });

  test('keeps the last warning when a later check fails', () async {
    final home = cubit();

    await home.load();
    repository.checkFailure = Exception('offline');
    await home.load();

    expect(home.state.missingWeek, previousWeek);
  });
}
