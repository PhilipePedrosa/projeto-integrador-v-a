import 'package:conecta/features/customer_account/domain/customer_account.dart';
import 'package:flutter/foundation.dart';

@immutable
class AccountState {
  const AccountState({
    this.account,
    this.pendingChanges = 0,
    this.lastSynchronizedAt,
  });

  final CustomerAccount? account;
  final int pendingChanges;
  final DateTime? lastSynchronizedAt;
}
