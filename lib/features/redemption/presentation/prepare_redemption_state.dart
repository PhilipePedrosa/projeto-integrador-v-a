import 'package:conecta/features/redemption/domain/redemption_step.dart';
import 'package:flutter/foundation.dart';

@immutable
class PrepareRedemptionState {
  const PrepareRedemptionState({this.step});

  final RedemptionStep? step;
}
