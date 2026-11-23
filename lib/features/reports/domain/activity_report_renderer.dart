import 'package:conecta/features/reports/domain/activity_entry.dart';
import 'package:conecta/features/reports/domain/report_format.dart';
import 'package:conecta/features/reports/domain/report_period.dart';

abstract interface class ActivityReportRenderer {
  Future<List<int>> render(
    ReportPeriod period,
    List<ActivityEntry> entries,
    ReportFormat format,
  );
}
