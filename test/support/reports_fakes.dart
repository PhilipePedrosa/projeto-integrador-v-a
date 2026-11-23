import 'package:conecta/features/reports/domain/operator_redemption_count.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:conecta/features/reports/domain/reports_repository.dart';

const sampleCounts = [
  OperatorRedemptionCount(
    name: 'João Pereira',
    username: 'joao.frentista',
    redemptions: 12,
  ),
  OperatorRedemptionCount(
    name: 'Ana Lima',
    username: 'ana.lima',
    redemptions: 1,
  ),
];

class FakeReportsRepository implements ReportsRepository {
  FakeReportsRepository({this.counts = sampleCounts});

  List<OperatorRedemptionCount> counts;
  Exception? failure;
  final periods = <ReportPeriod>[];

  @override
  Future<List<OperatorRedemptionCount>> redemptionsByOperator(
    ReportPeriod period,
  ) async {
    periods.add(period);

    if (failure case final failure?) {
      throw failure;
    }

    return counts;
  }
}
