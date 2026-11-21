import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:flutter/foundation.dart';

@immutable
class RedemptionOutcome {
  const RedemptionOutcome({required this.status, this.reason});

  final RedemptionStatus status;
  final String? reason;

  @override
  bool operator ==(Object other) {
    return other is RedemptionOutcome &&
        other.status == status &&
        other.reason == reason;
  }

  @override
  int get hashCode => Object.hash(status, reason);
}
