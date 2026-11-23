import 'package:flutter/foundation.dart';

@immutable
class OperatorRedemptionCount {
  const OperatorRedemptionCount({
    required this.name,
    required this.username,
    required this.redemptions,
  });

  final String name;
  final String username;
  final int redemptions;
}
