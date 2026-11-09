import 'package:conecta/core/domain/transaction_type.dart';
import 'package:conecta/core/domain/wallet_transaction.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/wallet/presentation/wallet_cubit.dart';
import 'package:conecta/features/wallet/presentation/wallet_state.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WalletPage extends StatelessWidget {
  const WalletPage({this.now = DateTime.now, super.key});

  static const _loadMoreDistance = 200.0;

  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: BlocBuilder<WalletCubit, WalletState>(
        builder: (context, state) => NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.extentAfter < _loadMoreDistance) {
              context.read<WalletCubit>().loadMoreTransactions();
            }

            return false;
          },
          child: CustomScrollView(
            slivers: [
              const CupertinoSliverNavigationBar(largeTitle: Text('Saldo')),
              if (state.isOffline)
                SliverToBoxAdapter(child: _OfflineNotice(state)),
              if (state.wallet != null)
                SliverToBoxAdapter(child: _BalanceCard(state)),
              ..._history(state.transactions),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _history(List<WalletTransaction> transactions) {
    if (transactions.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('Nenhuma transação ainda.')),
          ),
        ),
      ];
    }

    final today = now();
    final groups = <String, List<WalletTransaction>>{};

    for (final transaction in transactions) {
      final date = formatListDate(transaction.occurredAt.toLocal(), today);

      groups.putIfAbsent(date, () => []).add(transaction);
    }

    return [
      for (final MapEntry(key: date, value: items) in groups.entries)
        SliverToBoxAdapter(
          child: CupertinoListSection.insetGrouped(
            header: Text(date),
            children: [for (final item in items) _TransactionRow(item)],
          ),
        ),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice(this.state);

  final WalletState state;

  @override
  Widget build(BuildContext context) {
    final message = switch (state.lastSynchronizedAt) {
      final at? => 'Sem conexão. Dados de ${formatDateTime(at.toLocal())}.',
      null => 'Sem conexão. O saldo aparece depois da primeira sincronização.',
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Text(
        message,
        style: TextStyle(
          color: ConectaTheme.secondaryTextColor.resolveFrom(context),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard(this.state);

  static const _white = CupertinoColors.white;

  final WalletState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: BrandColors.green,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pontos disponíveis', style: TextStyle(color: _white)),
          Text(
            formatDecimal(state.wallet!.points),
            style: const TextStyle(
              color: _white,
              fontSize: 44,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Figure(
                  label: 'Litragem acumulada',
                  value: '${formatDecimal(state.totalLiters)} L',
                ),
              ),
              Expanded(
                child: _Figure(
                  label: 'Descontos disponíveis',
                  value: '${state.availableDiscounts}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: CupertinoColors.white, fontSize: 13),
        ),
        Text(
          value,
          style: const TextStyle(
            color: CupertinoColors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow(this.transaction);

  static const _titles = {
    TransactionType.refueling: 'Abastecimento',
    TransactionType.discountEarned: 'Desconto conquistado',
    TransactionType.discountExpired: 'Desconto expirado',
    TransactionType.redemption: 'Resgate de pontos',
  };

  final WalletTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
      fontSize: 15,
    );

    return CupertinoListTile(
      leadingSize: 44,
      leading: Text(
        formatTime(transaction.occurredAt.toLocal()),
        style: secondary,
      ),
      title: Text(_titles[transaction.type]!),
      subtitle: Text(transaction.description, style: secondary),
      trailing: _Value(transaction),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.transaction);

  static const _credit = CupertinoDynamicColor.withBrightness(
    color: BrandColors.deepGreen,
    darkColor: BrandColors.darkAccentGreen,
  );

  final WalletTransaction transaction;

  @override
  Widget build(BuildContext context) {
    return switch (transaction.type) {
      TransactionType.discountEarned => const _Badge(
        '+1',
        background: BrandColors.yellow,
      ),
      TransactionType.discountExpired => _Badge(
        '−1',
        background: CupertinoColors.systemGrey5.resolveFrom(context),
      ),
      _ => _points(context, transaction.points ?? Decimal.zero),
    };
  }

  Widget _points(BuildContext context, Decimal points) {
    final isCredit = points >= Decimal.zero;

    return Text(
      isCredit ? '+${formatDecimal(points)}' : '−${formatDecimal(-points)}',
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: isCredit
            ? _credit.resolveFrom(context)
            : CupertinoColors.label.resolveFrom(context),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, {required this.background});

  final String label;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: background == BrandColors.yellow
                ? CupertinoColors.black
                : CupertinoColors.label.resolveFrom(context),
          ),
        ),
      ),
    );
  }
}
