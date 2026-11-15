import 'package:conecta/core/domain/role.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:flutter/foundation.dart';

@immutable
class OperatorEditState {
  const OperatorEditState({
    required this.name,
    required this.role,
    this.nameError,
    this.errorMessage,
    this.isBusy = false,
    this.saved,
  });

  final String name;
  final Role role;
  final String? nameError;
  final String? errorMessage;
  final bool isBusy;
  final Operator? saved;

  OperatorEditState copyWith({
    String? name,
    Role? role,
    String? nameError,
    String? errorMessage,
    bool? isBusy,
    Operator? saved,
  }) {
    return OperatorEditState(
      name: name ?? this.name,
      role: role ?? this.role,
      nameError: nameError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      saved: saved,
    );
  }
}
