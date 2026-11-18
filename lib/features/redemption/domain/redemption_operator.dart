import 'package:flutter/foundation.dart';

@immutable
class RedemptionOperator {
  const RedemptionOperator({
    required this.id,
    required this.username,
    required this.name,
    this.accessToken,
  });

  final String id;
  final String username;
  final String name;
  final String? accessToken;

  RedemptionOperator withAccessToken(String token) {
    return RedemptionOperator(
      id: id,
      username: username,
      name: name,
      accessToken: token,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is RedemptionOperator &&
        other.id == id &&
        other.accessToken == accessToken;
  }

  @override
  int get hashCode => Object.hash(id, accessToken);
}
