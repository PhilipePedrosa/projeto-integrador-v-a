import 'package:conecta/features/reports/domain/operator_redemption_count.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:conecta/features/reports/domain/reports_repository.dart';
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

  static Map<String, Object> _period(ReportPeriod period) {
    return {'p_start': _date(period.start), 'p_end': _date(period.end)};
  }

  static String _date(DateTime date) {
    String twoDigits(int value) => value.toString().padLeft(2, '0');

    return '${date.year}-${twoDigits(date.month)}-${twoDigits(date.day)}';
  }
}
