import 'package:conecta/core/domain/refueling.dart';
import 'package:conecta/core/domain/transaction_type.dart';
import 'package:conecta/core/domain/wallet_transaction.dart';
import 'package:conecta/core/presentation/components/large_title_scaffold.dart';
import 'package:conecta/core/presentation/components/redeem_button.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/wallet/presentation/wallet_cubit.dart';
import 'package:conecta/features/wallet/presentation/wallet_state.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WalletPage extends StatelessWidget {
  const WalletPage({
    required this.onRedeem,
    this.now = DateTime.now,
    super.key,
  });

  static const _loadMoreDistance = 200.0;

  final VoidCallback onRedeem;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    return LargeTitleScaffold(
      title: 'Saldo',
      backgroundColor: CupertinoColors.systemGroupedBackground,
      builder: (context, scrollController, largeTitle) =>
          BlocBuilder<WalletCubit, WalletState>(
            builder: (context, state) =>
                NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.extentAfter < _loadMoreDistance) {
                      _loadMore(context.read<WalletCubit>(), state.segment);
                    }

                    return false;
                  },
                  child: CustomScrollView(
                    controller: scrollController,
                    slivers: [
                      largeTitle,
                      if (state.isOffline)
                        SliverToBoxAdapter(child: _OfflineNotice(state)),
                      if (state.wallet != null)
                        SliverToBoxAdapter(
                          child: _BalanceCard(state, onRedeem: onRedeem),
                        ),
                      SliverToBoxAdapter(child: _SegmentControl(state.segment)),
                      ...switch (state.segment) {
                        WalletSegment.history => _history(state.transactions),
                        WalletSegment.refuelings => _refuelings(
                          state.refuelings,
                        ),
                      },
                    ],
                  ),
                ),
          ),
    );
  }

  static void _loadMore(WalletCubit cubit, WalletSegment segment) {
    switch (segment) {
      case WalletSegment.history:
        cubit.loadMoreTransactions();
      case WalletSegment.refuelings:
        cubit.loadMoreRefuelings();
    }
  }

  List<Widget> _refuelings(List<Refueling> refuelings) {
    if (refuelings.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Text('Nenhum abastecimento contabilizado ainda.'),
            ),
          ),
        ),
      ];
    }

    final today = now();
    final groups = <String, List<Refueling>>{};

    for (final refueling in refuelings) {
      final month = _monthLabel(refueling.soldAt.toLocal(), today);

      groups.putIfAbsent(month, () => []).add(refueling);
    }

    return [
      for (final MapEntry(key: month, value: items) in groups.entries)
        SliverToBoxAdapter(
          child: CupertinoListSection.insetGrouped(
            header: Text(month),
            children: [
              for (final item in items) _RefuelingRow(item, today: today),
            ],
          ),
        ),
      const SliverToBoxAdapter(child: SizedBox(height: 24)),
    ];
  }

  static const _months = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  static String _monthLabel(DateTime date, DateTime today) {
    final month = _months[date.month - 1];

    return date.year == today.year ? month : '$month de ${date.year}';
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

class _SegmentControl extends StatelessWidget {
  const _SegmentControl(this.segment);

  final WalletSegment segment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: CupertinoSlidingSegmentedControl<WalletSegment>(
        groupValue: segment,
        onValueChanged: (value) =>
            context.read<WalletCubit>().chooseSegment(value!),
        children: const {
          WalletSegment.history: _Segment('Histórico'),
          WalletSegment.refuelings: _Segment('Abastecimentos'),
        },
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 48, child: Center(child: Text(label)));
  }
}

class _RefuelingRow extends StatelessWidget {
  const _RefuelingRow(this.refueling, {required this.today});

  static const _points = CupertinoDynamicColor.withBrightness(
    color: BrandColors.deepGreen,
    darkColor: BrandColors.darkAccentGreen,
  );

  final Refueling refueling;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final soldAt = refueling.soldAt.toLocal();
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
      fontSize: 15,
    );

    return CupertinoListTile(
      title: Text(refueling.fuel.name),
      subtitle: Wrap(
        spacing: 12,
        children: [
          Text(formatListDate(soldAt, today), style: secondary),
          Text(formatTime(soldAt), style: secondary),
          Text(
            '${formatDecimal(refueling.liters)} L a '
            '${formatMoney(refueling.unitPrice)}',
            style: secondary,
          ),
        ],
      ),
      trailing: Text(
        '+${formatDecimal(refueling.points ?? Decimal.zero)}',
        style: TextStyle(
          color: _points.resolveFrom(context),
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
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
  const _BalanceCard(this.state, {required this.onRedeem});

  static const _white = CupertinoColors.white;

  final WalletState state;
  final VoidCallback onRedeem;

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
          const SizedBox(height: 16),
          RedeemButton(onPressed: onRedeem),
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
