import 'dart:async';

import 'package:conecta/core/domain/wallet.dart';
import 'package:conecta/features/wallet/domain/wallet_repository.dart';
import 'package:conecta/features/wallet/presentation/wallet_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WalletCubit extends Cubit<WalletState> {
  WalletCubit({required this._walletRepository, this._now = DateTime.now})
    : super(const WalletState());

  static const _pageSize = 50;

  final WalletRepository _walletRepository;
  final DateTime Function() _now;
  StreamSubscription<Wallet?>? _subscription;
  var _loadingMore = false;

  Future<void> load() async {
    _subscription = _walletRepository.watch().listen(_showWallet);
    await _loadFirstPage();

    try {
      await _walletRepository.synchronize();
      await _loadFirstPage();
    } on Exception {
      emit(
        state.copyWith(
          isOffline: true,
          lastSynchronizedAt: await _walletRepository.lastSynchronizedAt(),
        ),
      );
    }
  }

  Future<void> loadMoreTransactions() async {
    if (!state.hasMoreTransactions || _loadingMore) {
      return;
    }

    _loadingMore = true;

    final page = state.transactions.length ~/ _pageSize;
    final next = await _walletRepository.transactions(page: page);

    _loadingMore = false;
    emit(
      state.copyWith(
        transactions: [...state.transactions, ...next],
        hasMoreTransactions: next.length == _pageSize,
      ),
    );
  }

  Future<void> chooseSegment(WalletSegment segment) async {
    emit(state.copyWith(segment: segment));

    if (segment == WalletSegment.refuelings) {
      final first = await _walletRepository.refuelings(page: 0);

      emit(
        state.copyWith(
          refuelings: first,
          hasMoreRefuelings: first.length == _pageSize,
        ),
      );
    }
  }

  Future<void> loadMoreRefuelings() async {
    if (!state.hasMoreRefuelings || _loadingMore) {
      return;
    }

    _loadingMore = true;

    final page = state.refuelings.length ~/ _pageSize;
    final next = await _walletRepository.refuelings(page: page);

    _loadingMore = false;
    emit(
      state.copyWith(
        refuelings: [...state.refuelings, ...next],
        hasMoreRefuelings: next.length == _pageSize,
      ),
    );
  }

  void _showWallet(Wallet? wallet) {
    if (wallet == null) {
      return;
    }

    emit(
      state.copyWith(
        wallet: wallet,
        availableDiscounts: wallet.availableDiscounts(_now()).length,
      ),
    );
  }

  Future<void> _loadFirstPage() async {
    final first = await _walletRepository.transactions(page: 0);

    emit(
      state.copyWith(
        transactions: first,
        hasMoreTransactions: first.length == _pageSize,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();

    return super.close();
  }
}
