import 'package:conecta/features/reports/domain/report_format.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:flutter/foundation.dart';

@immutable
class ActivityReportState {
  const ActivityReportState({
    required this.period,
    this.format = ReportFormat.pdf,
    this.isBusy = false,
    this.errorMessage,
  });

  final ReportPeriod period;
  final ReportFormat format;
  final bool isBusy;
  final String? errorMessage;

  ActivityReportState copyWith({
    ReportPeriod? period,
    ReportFormat? format,
    bool? isBusy,
    String? errorMessage,
  }) {
    return ActivityReportState(
      period: period ?? this.period,
      format: format ?? this.format,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: errorMessage,
    );
  }
}
