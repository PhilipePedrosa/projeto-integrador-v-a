import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:flutter/foundation.dart';

enum ReadyFailure { bluetoothOff, offline }

@immutable
class ReadyToRedeemState {
  const ReadyToRedeemState({this.presence, this.failure});

  final Presence? presence;
  final ReadyFailure? failure;
}
