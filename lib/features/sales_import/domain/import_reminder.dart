import 'package:conecta/features/sales_import/domain/import_week.dart';

abstract interface class ImportReminder {
  Future<void> show(ImportWeek week);

  Future<void> schedule(ImportWeek week, DateTime at);

  Future<void> cancelScheduled();
}
