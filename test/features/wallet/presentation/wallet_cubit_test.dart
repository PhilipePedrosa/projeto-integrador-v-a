import 'package:conecta/core/domain/transaction_type.dart';
import 'package:conecta/features/wallet/presentation/wallet_cubit.dart';
import 'package:conecta/features/wallet/presentation/wallet_state.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/wallet_fakes.dart';

void main() {
  final now = DateTime(2026, 11, 10, 22);

  WalletCubit cubit(FakeWalletRepository repository) {
    return WalletCubit(walletRepository: repository, now: () => now);
  }

  test('shows the points, the liters and the available discounts '
      '(criterion 1)', () async {
    final wallet = cubit(FakeWalletRepository(stored: sampleWallet));

    await wallet.load();

    expect(wallet.state.wallet?.points, Decimal.parse('248.50'));
    expect(wallet.state.totalLiters, Decimal.parse('291.00'));
    expect(wallet.state.availableDiscounts, 1);
    await wallet.close();
  });

  test('shows the wallet that arrives with the synchronization', () async {
    final repository = FakeWalletRepository()..remoteWallet = sampleWallet;
    final wallet = cubit(repository);

    await wallet.load();
    await pumpEventQueue();

    expect(repository.synchronizations, 1);
    expect(wallet.state.wallet, sampleWallet);
    expect(wallet.state.isOffline, isFalse);
    await wallet.close();
  });

  test('shows the history from the newest transaction (criterion 2)', () async {
    final wallet = cubit(FakeWalletRepository(stored: sampleWallet));

    await wallet.load();

    expect(
      wallet.state.transactions.first.type,
      TransactionType.discountEarned,
    );
    expect(wallet.state.transactions, hasLength(4));
    expect(wallet.state.hasMoreTransactions, isFalse);
    await wallet.close();
  });

  test('shows the transactions that arrive with the synchronization', () async {
    final repository = FakeWalletRepository(stored: sampleWallet, history: [])
      ..remoteHistory = sampleHistory;
    final wallet = cubit(repository);

    await wallet.load();

    expect(wallet.state.transactions, hasLength(4));
    await wallet.close();
  });

  test('shows the stored data and the last synchronization when offline '
      '(criterion 3)', () async {
    final lastSynchronization = DateTime(2026, 11, 9, 21, 5);
    final wallet = cubit(
      FakeWalletRepository(
        stored: sampleWallet,
        offline: true,
        lastSynchronization: lastSynchronization,
      ),
    );

    await wallet.load();

    expect(wallet.state.isOffline, isTrue);
    expect(wallet.state.lastSynchronizedAt, lastSynchronization);
    expect(wallet.state.wallet, sampleWallet);
    expect(wallet.state.transactions, hasLength(4));
    await wallet.close();
  });

  test(
    'loads the next page of the history at the end of the list (RNF20)',
    () async {
      final repository = FakeWalletRepository(
        stored: sampleWallet,
        history: [
          for (var index = 0; index < 55; index++)
            sampleTransaction(DateTime(2026, 9, 1).add(Duration(hours: index))),
        ],
      );
      final wallet = cubit(repository);

      await wallet.load();

      expect(wallet.state.transactions, hasLength(50));
      expect(wallet.state.hasMoreTransactions, isTrue);

      await wallet.loadMoreTransactions();
      await wallet.loadMoreTransactions();

      expect(wallet.state.transactions, hasLength(55));
      expect(wallet.state.hasMoreTransactions, isFalse);
      expect(repository.requestedPages, [0, 0, 1]);
      await wallet.close();
    },
  );

  group('refuelings (HU14)', () {
    test('starts on the history and switches to the refuelings', () async {
      final repository = FakeWalletRepository(stored: sampleWallet);
      final wallet = cubit(repository);

      await wallet.load();

      expect(wallet.state.segment, WalletSegment.history);

      await wallet.chooseSegment(WalletSegment.refuelings);

      expect(wallet.state.segment, WalletSegment.refuelings);
      expect(wallet.state.refuelings, sampleRefuelings);
      expect(wallet.state.hasMoreRefuelings, isFalse);
    });

    test('loads the next page of the refuelings at the end of the list '
        '(criterion 2)', () async {
      final repository = FakeWalletRepository(
        stored: sampleWallet,
        refuelings: [
          for (var index = 0; index < 55; index++)
            sampleRefueling(DateTime(2026, 9, 1).add(Duration(hours: index))),
        ],
      );
      final wallet = cubit(repository);

      await wallet.load();
      await wallet.chooseSegment(WalletSegment.refuelings);

      expect(wallet.state.refuelings, hasLength(50));
      expect(wallet.state.hasMoreRefuelings, isTrue);

      await wallet.loadMoreRefuelings();
      await wallet.loadMoreRefuelings();

      expect(wallet.state.refuelings, hasLength(55));
      expect(wallet.state.hasMoreRefuelings, isFalse);
      expect(repository.requestedRefuelingPages, [0, 1]);
    });
  });
}
