import 'package:conecta/features/hot_petro_mode/domain/counter_redemption.dart';
import 'package:flutter/foundation.dart';

@immutable
class HotPetroModeState {
  const HotPetroModeState({this.redemptions});

  final List<CounterRedemption>? redemptions;
}
