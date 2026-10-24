import 'package:flutter/foundation.dart';

@immutable
class SignOutState {
  const SignOutState({
    this.isBusy = false,
    this.signedOut = false,
    this.errorMessage,
  });

  final bool isBusy;
  final bool signedOut;
  final String? errorMessage;
}
