import 'package:conecta/features/operators/domain/operator.dart';
import 'package:flutter/foundation.dart';

@immutable
class UsersState {
  const UsersState({this.active = true, this.operators, this.errorMessage});

  final bool active;
  final List<Operator>? operators;
  final String? errorMessage;
}
