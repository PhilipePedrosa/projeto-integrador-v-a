import 'package:conecta/features/reports/domain/activity_entry.dart';
import 'package:conecta/features/reports/domain/operator_redemption_count.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:conecta/features/reports/domain/reports_repository.dart';
import 'package:decimal/decimal.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseReportsRepository implements ReportsRepository {
  const SupabaseReportsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<OperatorRedemptionCount>> redemptionsByOperator(
    ReportPeriod period,
  ) async {
    final rows = await _client.rest.rpc<List<dynamic>>(
      'redemptions_by_operator',
      params: _period(period),
    );

    return [
      for (final row in rows.cast<Map<String, Object?>>())
        OperatorRedemptionCount(
          name: row['name']! as String,
          username: row['username']! as String,
          redemptions: row['redemptions']! as int,
        ),
    ];
  }

  @override
  Future<List<ActivityEntry>> activity(ReportPeriod period) async {
    final rows = await _client.rest.rpc<List<dynamic>>(
      'activity_report',
      params: _period(period),
    );

    return [
      for (final row in rows.cast<Map<String, Object?>>())
        ActivityEntry(
          occurredAt: DateTime.parse(row['occurred_at']! as String),
          kind: row['kind'] == 'Resgate'
              ? ActivityKind.redemption
              : ActivityKind.refueling,
          customer: row['customer']! as String,
          operator: row['operator'] as String?,
          items: row['items'] as String?,
          fuel: row['fuel'] as String?,
          liters: _decimal(row['liters']),
          points: _decimal(row['points'])!,
        ),
    ];
  }

  static Decimal? _decimal(Object? value) {
    return value == null ? null : Decimal.parse('$value');
  }

  static Map<String, Object> _period(ReportPeriod period) {
    return {'p_start': _date(period.start), 'p_end': _date(period.end)};
  }

  static String _date(DateTime date) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');

    return '${date.year}-${twoDigits(date.month)}-${twoDigits(date.day)}';
  }
}
