import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:flutter/foundation.dart';

enum ReadyFailure { bluetoothOff, offline }

@immutable
class ReadyToRedeemState {
  const ReadyToRedeemState({
    this.presence,
    this.failure,
    this.stage = PairingStage.searching,
    this.operatorName,
    this.notice,
  });

  final Presence? presence;
  final ReadyFailure? failure;
  final PairingStage stage;
  final String? operatorName;
  final String? notice;
}
