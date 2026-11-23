import 'package:conecta/features/reports/domain/operator_redemption_count.dart';
import 'package:conecta/features/reports/domain/report_errors.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:conecta/features/reports/domain/reports_repository.dart';

class CountRedemptionsByOperator {
  const CountRedemptionsByOperator(this._repository);

  final ReportsRepository _repository;

  Future<List<OperatorRedemptionCount>> execute(ReportPeriod period) async {
    if (!period.isValid) {
      throw const InvalidPeriod();
    }

    return _repository.redemptionsByOperator(period);
  }
}
