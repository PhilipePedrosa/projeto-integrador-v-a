import 'package:flutter/foundation.dart';

@immutable
class MarketingConsentState {
  const MarketingConsentState({
    this.granted,
    this.isBusy = false,
    this.errorMessage,
  });

  final bool? granted;
  final bool isBusy;
  final String? errorMessage;
}
