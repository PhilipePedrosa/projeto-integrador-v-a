import 'dart:async';

import 'package:conecta/features/customer_account/domain/customer_account.dart';
import 'package:conecta/features/customer_account/domain/manage_account.dart';
import 'package:conecta/features/customer_account/presentation/account_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/customer_account/presentation/account_state.dart';

class AccountCubit extends Cubit<AccountState> {
  AccountCubit({
    required this._manageAccount,
    this._retryInterval = defaultRetryInterval,
  }) : super(const AccountState());

  static const defaultRetryInterval = Duration(seconds: 30);

  final ManageAccount _manageAccount;
  final Duration _retryInterval;
  StreamSubscription<CustomerAccount?>? _accounts;
  Timer? _retry;

  Future<void> start() async {
    _accounts = _manageAccount.watch().listen(_show);
    await refresh();
  }

  Future<void> refresh() async {
    _retry?.cancel();

    try {
      await _manageAccount.synchronize();
    } on Exception {
      // The data kept on the device stays on the screen.
    }

    if (isClosed) {
      return;
    }

    final pending = await _manageAccount.pendingChanges();
    final synchronizedAt = await _manageAccount.lastSynchronizedAt();

    if (isClosed) {
      return;
    }

    emit(
      AccountState(
        account: state.account,
        pendingChanges: pending,
        lastSynchronizedAt: synchronizedAt,
      ),
    );

    if (pending > 0) {
      _retry = Timer(_retryInterval, refresh);
    }
  }

  void _show(CustomerAccount? account) {
    emit(
      AccountState(
        account: account,
        pendingChanges: state.pendingChanges,
        lastSynchronizedAt: state.lastSynchronizedAt,
      ),
    );
  }

  @override
  Future<void> close() async {
    _retry?.cancel();
    await _accounts?.cancel();

    return super.close();
  }
}
