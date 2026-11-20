import 'package:conecta/features/redemption/domain/operator_redemption.dart';
import 'package:flutter/foundation.dart';

@immutable
class AttendantHomeState {
  const AttendantHomeState({this.redemptions});

  final List<OperatorRedemption>? redemptions;
}
