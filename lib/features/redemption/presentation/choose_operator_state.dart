import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:flutter/foundation.dart';

@immutable
class ChooseOperatorState {
  const ChooseOperatorState({
    this.operators,
    this.current,
    this.selected,
    this.password = '',
    this.errorMessage,
    this.isBusy = false,
    this.chosen,
  });

  final List<RedemptionOperator>? operators;
  final RedemptionOperator? current;
  final RedemptionOperator? selected;
  final String password;
  final String? errorMessage;
  final bool isBusy;
  final RedemptionOperator? chosen;

  ChooseOperatorState copyWith({
    RedemptionOperator? selected,
    String? password,
    String? errorMessage,
    bool? isBusy,
    RedemptionOperator? chosen,
  }) {
    return ChooseOperatorState(
      operators: operators,
      current: current,
      selected: selected ?? this.selected,
      password: password ?? this.password,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      chosen: chosen ?? this.chosen,
    );
  }
}
