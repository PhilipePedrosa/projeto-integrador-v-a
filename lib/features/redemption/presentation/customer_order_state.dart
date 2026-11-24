import 'package:flutter/foundation.dart';

@immutable
class CustomerOrderState {
  const CustomerOrderState({
    this.isBusy = false,
    this.errorMessage,
    this.sentId,
  });

  final bool isBusy;
  final String? errorMessage;
  final String? sentId;
}
