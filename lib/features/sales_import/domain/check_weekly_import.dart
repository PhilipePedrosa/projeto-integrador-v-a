import 'package:conecta/features/sales_import/domain/distribution_schedule.dart';
import 'package:conecta/features/sales_import/domain/import_reminder.dart';
import 'package:conecta/features/sales_import/domain/import_week.dart';
import 'package:conecta/features/sales_import/domain/sales_import_repository.dart';

class CheckWeeklyImport {
  const CheckWeeklyImport(this._repository, this._reminder);

  final SalesImportRepository _repository;
  final ImportReminder _reminder;

  Future<ImportWeek?> execute(DateTime now) async {
    final previousWeek = ImportWeek.before(now);
    final missing = !await _repository.weekImported(now);

    if (missing) {
      await _reminder.show(previousWeek);
    }

    final nextMonday = nextDistribution(now);

    if (await _repository.weekImported(nextMonday)) {
      await _reminder.cancelScheduled();
    } else {
      await _reminder.schedule(ImportWeek.before(nextMonday), nextMonday);
    }

    return missing ? previousWeek : null;
  }
}
