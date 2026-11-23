import 'package:conecta/features/reports/domain/activity_entry.dart';
import 'package:conecta/features/reports/domain/activity_report_renderer.dart';
import 'package:conecta/features/reports/domain/operator_redemption_count.dart';
import 'package:conecta/features/reports/domain/report_file.dart';
import 'package:conecta/features/reports/domain/report_format.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:conecta/features/reports/domain/report_sharer.dart';
import 'package:conecta/features/reports/domain/reports_repository.dart';
import 'package:decimal/decimal.dart';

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

final sampleActivity = [
  ActivityEntry(
    occurredAt: DateTime(2026, 11, 3, 8, 15),
    kind: ActivityKind.refueling,
    customer: 'Maria Souza',
    fuel: 'Gasolina comum',
    liters: Decimal.parse('38.2'),
    points: Decimal.parse('38.2'),
  ),
  ActivityEntry(
    occurredAt: DateTime(2026, 11, 20, 14, 32),
    kind: ActivityKind.redemption,
    customer: 'Maria Souza',
    operator: 'João Pereira',
    items: '2× Lavagem simples',
    points: Decimal.fromInt(160),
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

  @override
  Future<List<ActivityEntry>> activity(ReportPeriod period) async {
    periods.add(period);

    if (failure case final failure?) {
      throw failure;
    }

    return sampleActivity;
  }
}

class FakeActivityReportRenderer implements ActivityReportRenderer {
  final rendered = <(ReportPeriod, List<ActivityEntry>, ReportFormat)>[];

  @override
  Future<List<int>> render(
    ReportPeriod period,
    List<ActivityEntry> entries,
    ReportFormat format,
  ) async {
    rendered.add((period, entries, format));

    return [1, 2, 3];
  }
}

class FakeReportSharer implements ReportSharer {
  final files = <ReportFile>[];

  @override
  Future<void> share(ReportFile file) async => files.add(file);
}
