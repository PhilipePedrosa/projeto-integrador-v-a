import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:flutter/foundation.dart';

@immutable
class AwaitingConfirmationState {
  const AwaitingConfirmationState({this.outcome, this.isCancelling = false});

  final RedemptionOutcome? outcome;
  final bool isCancelling;
}
