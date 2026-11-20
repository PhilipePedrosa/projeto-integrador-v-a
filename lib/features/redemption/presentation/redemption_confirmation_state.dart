import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/incoming_redemption.dart';
import 'package:flutter/foundation.dart';

@immutable
class RedemptionConfirmationState {
  const RedemptionConfirmationState({
    this.request,
    this.result,
    this.isBusy = false,
    this.errorMessage,
  });

  final IncomingRedemption? request;
  final ConfirmationResult? result;
  final bool isBusy;
  final String? errorMessage;
}
