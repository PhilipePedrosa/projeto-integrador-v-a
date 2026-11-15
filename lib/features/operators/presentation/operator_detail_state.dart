import 'package:conecta/features/operators/domain/operator.dart';
import 'package:flutter/foundation.dart';

@immutable
class OperatorDetailState {
  const OperatorDetailState({
    required this.operator,
    this.isBusy = false,
    this.errorMessage,
  });

  final Operator operator;
  final bool isBusy;
  final String? errorMessage;
}
