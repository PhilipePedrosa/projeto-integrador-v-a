import 'package:conecta/features/redemption/domain/receipt.dart';
import 'package:flutter/foundation.dart';

@immutable
sealed class ConfirmationResult {
  const ConfirmationResult();
}

final class Completed extends ConfirmationResult {
  const Completed(this.receipt);

  final Receipt receipt;

  @override
  bool operator ==(Object other) =>
      other is Completed && other.receipt == receipt;

  @override
  int get hashCode => receipt.hashCode;
}

final class NotCompleted extends ConfirmationResult {
  const NotCompleted(this.reason);

  final String reason;

  @override
  bool operator ==(Object other) =>
      other is NotCompleted && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;
}
