import 'package:conecta/features/reports/domain/count_redemptions_by_operator.dart';
import 'package:conecta/features/reports/domain/report_errors.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:conecta/features/reports/presentation/redemptions_by_operator_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/reports/presentation/redemptions_by_operator_state.dart';

class RedemptionsByOperatorCubit extends Cubit<RedemptionsByOperatorState> {
  RedemptionsByOperatorCubit({
    required this._countRedemptionsByOperator,
    DateTime Function() now = DateTime.now,
  }) : super(
         RedemptionsByOperatorState(period: ReportPeriod.currentMonth(now())),
       );

  static const invalidPeriod = 'O fim do período vem antes do início.';
  static const loadFailed = 'Não foi possível consultar. Tente de novo.';

  final CountRedemptionsByOperator _countRedemptionsByOperator;

  Future<void> load() => _show(state.period);

  Future<void> chooseStart(DateTime start) =>
      _show(state.period.withStart(start));

  Future<void> chooseEnd(DateTime end) => _show(state.period.withEnd(end));

  Future<void> _show(ReportPeriod period) async {
    emit(RedemptionsByOperatorState(period: period, counts: state.counts));

    try {
      emit(
        RedemptionsByOperatorState(
          period: period,
          counts: await _countRedemptionsByOperator.execute(period),
        ),
      );
    } on InvalidPeriod {
      emit(
        RedemptionsByOperatorState(
          period: period,
          counts: state.counts,
          errorMessage: invalidPeriod,
        ),
      );
    } on Exception {
      emit(
        RedemptionsByOperatorState(
          period: period,
          counts: state.counts,
          errorMessage: loadFailed,
        ),
      );
    }
  }
}
