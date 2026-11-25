import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:flutter/foundation.dart';

@immutable
class CustomerOrderState {
  const CustomerOrderState({
    this.stage = PairingStage.pairing,
    this.isBusy = false,
    this.errorMessage,
    this.sentId,
    this.exited = false,
    this.exitNotice,
  });

  final PairingStage stage;
  final bool isBusy;
  final String? errorMessage;
  final String? sentId;
  final bool exited;
  final String? exitNotice;

  bool get canSend => stage == PairingStage.paired && !isBusy;

  CustomerOrderState copyWith({
    PairingStage? stage,
    bool? isBusy,
    String? errorMessage,
    String? sentId,
  }) {
    return CustomerOrderState(
      stage: stage ?? this.stage,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: errorMessage,
      sentId: sentId ?? this.sentId,
    );
  }
}
