import 'package:flutter/foundation.dart';

@immutable
class PresencePairing {
  const PresencePairing({
    required this.customerSeenAt,
    this.operatorId,
    this.operatorName,
    this.operatorSeenAt,
    this.acknowledged = false,
    this.requested = false,
  });

  static const silence = Duration(seconds: 10);

  final String? operatorId;
  final String? operatorName;
  final bool acknowledged;
  final bool requested;
  final DateTime customerSeenAt;
  final DateTime? operatorSeenAt;

  bool get isPaired => operatorId != null;

  bool get operatorSilent =>
      operatorSeenAt != null &&
      customerSeenAt.difference(operatorSeenAt!) > silence;

  bool get customerSilent =>
      operatorSeenAt != null &&
      operatorSeenAt!.difference(customerSeenAt) > silence;
}
