import 'package:conecta/features/reports/domain/generate_activity_report.dart';
import 'package:conecta/features/reports/domain/report_errors.dart';
import 'package:conecta/features/reports/domain/report_format.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:conecta/features/reports/presentation/activity_report_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/reports/presentation/activity_report_state.dart';

class ActivityReportCubit extends Cubit<ActivityReportState> {
  ActivityReportCubit({
    required this._generateActivityReport,
    DateTime Function() now = DateTime.now,
  }) : super(ActivityReportState(period: ReportPeriod.currentMonth(now())));

  static const invalidPeriod = 'O fim do período vem antes do início.';
  static const generationFailed =
      'Não foi possível gerar o relatório. Tente de novo.';

  final GenerateActivityReport _generateActivityReport;

  void chooseStart(DateTime start) {
    emit(state.copyWith(period: state.period.withStart(start)));
  }

  void chooseEnd(DateTime end) {
    emit(state.copyWith(period: state.period.withEnd(end)));
  }

  void chooseFormat(ReportFormat format) =>
      emit(state.copyWith(format: format));

  Future<void> generate() async {
    emit(state.copyWith(isBusy: true));

    try {
      await _generateActivityReport.execute(state.period, state.format);
      emit(state.copyWith(isBusy: false));
    } on InvalidPeriod {
      emit(state.copyWith(isBusy: false, errorMessage: invalidPeriod));
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: generationFailed));
    }
  }
}
