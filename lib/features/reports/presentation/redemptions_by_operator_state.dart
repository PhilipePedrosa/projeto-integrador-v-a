import 'package:conecta/features/reports/domain/operator_redemption_count.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:flutter/foundation.dart';

@immutable
class RedemptionsByOperatorState {
  const RedemptionsByOperatorState({
    required this.period,
    this.counts,
    this.errorMessage,
  });

  final ReportPeriod period;
  final List<OperatorRedemptionCount>? counts;
  final String? errorMessage;
}
