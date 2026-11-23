import 'package:conecta/features/reports/domain/activity_entry.dart';
import 'package:conecta/features/reports/domain/operator_redemption_count.dart';
import 'package:conecta/features/reports/domain/report_period.dart';

abstract interface class ReportsRepository {
  Future<List<OperatorRedemptionCount>> redemptionsByOperator(
    ReportPeriod period,
  );

  Future<List<ActivityEntry>> activity(ReportPeriod period);
}
