import 'package:flutter/foundation.dart';

@immutable
class ProfileState {
  const ProfileState({
    this.isBusy = false,
    this.signedOut = false,
    this.errorMessage,
  });

  final bool isBusy;
  final bool signedOut;
  final String? errorMessage;
}
