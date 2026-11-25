import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:conecta/features/redemption/domain/presence.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/presentation/order_items.dart';
import 'package:conecta/features/redemption/presentation/pairing_label.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_cubit.dart';
import 'package:conecta/features/redemption/presentation/receipt_lines.dart';
import 'package:conecta/features/redemption/presentation/redemption_waves.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ReadyToRedeemPage extends StatelessWidget {
  const ReadyToRedeemPage({
    required this.order,
    required this.onClose,
    super.key,
  });

  static const wavesKey = Key('redemption-waves');

  final RedemptionCart order;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: const ConectaNavigationBar(
        automaticallyImplyLeading: false,
        title: 'Resgatar pontos',
      ),
      child: SafeArea(
        child: BlocBuilder<ReadyToRedeemCubit, ReadyToRedeemState>(
          builder: (context, state) => switch (state) {
            ReadyToRedeemState(:final presence?) => _Visible(
              presence,
              order,
              state: state,
              onCancel: onClose,
            ),
            ReadyToRedeemState(:final failure?) => _Failure(failure),
            _ => const Center(child: CupertinoActivityIndicator()),
          },
        ),
      ),
    );
  }
}

class _Visible extends StatelessWidget {
  const _Visible(
    this.presence,
    this.order, {
    required this.state,
    required this.onCancel,
  });

  static const _wavesHeight = 220.0;

  final Presence presence;
  final RedemptionCart order;
  final ReadyToRedeemState state;
  final VoidCallback onCancel;

  String get _label => switch ((state.stage, state.operatorName)) {
    (PairingStage.paired, final name?) => 'Conectado com $name',
    (PairingStage.pairing, final name?) => 'Conectando com $name',
    _ => 'Procurando o frentista',
  };

  String get _heading => switch (state.operatorName) {
    final name? => '$name está conferindo o seu pedido',
    null => 'Aproxime-se do frentista',
  };

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          const SizedBox(height: 8),
          PairingLabel(stage: state.stage, text: _label),
          if (state.notice case final notice?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                notice,
                textAlign: TextAlign.center,
                style: secondary,
              ),
            ),
          const SizedBox(
            height: _wavesHeight,
            child: Center(
              child: RedemptionWaves(key: ReadyToRedeemPage.wavesKey),
            ),
          ),
          Text(
            _heading,
            textAlign: TextAlign.center,
            style: CupertinoTheme.of(context).textTheme.navLargeTitleTextStyle
                .copyWith(fontSize: 26),
          ),
          const SizedBox(height: 12),
          Text(
            'O seu aparelho está visível para o posto como '
            '${presence.customerName}',
            textAlign: TextAlign.center,
            style: secondary,
          ),
          CupertinoListSection.insetGrouped(
            margin: const EdgeInsets.only(top: 24),
            header: const Text('Pedido'),
            children: [
              for (final item in orderItems(order))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ReceiptLine(item, quantityApart: true),
                ),
              CupertinoListTile(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
                title: const Text('Total do pedido'),
                trailing: Text('${formatDecimal(order.total)} pts'),
              ),
            ],
          ),
          CupertinoListSection.insetGrouped(
            margin: const EdgeInsets.symmetric(vertical: 24),
            children: [
              CupertinoListTile(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 12),
                title: const Text('Saldo disponível'),
                trailing: Text(
                  '${formatDecimal(presence.points)} pts',
                  style: TextStyle(
                    color: CupertinoTheme.of(context).primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Text(
            'Mantenha esta tela aberta até concluir o resgate.',
            textAlign: TextAlign.center,
            style: secondary.copyWith(fontSize: 13),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: SizedBox(
              width: double.infinity,
              child: CupertinoButton.tinted(
                onPressed: onCancel,
                child: Text(
                  'Cancelar resgate',
                  style: TextStyle(
                    color: ConectaTheme.errorColor.resolveFrom(context),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure(this.failure);

  final ReadyFailure failure;

  @override
  Widget build(BuildContext context) {
    final message = switch (failure) {
      ReadyFailure.bluetoothOff =>
        'Ligue o Bluetooth para que o posto encontre o seu aparelho.',
      ReadyFailure.offline =>
        'Não foi possível falar com o servidor. Confira a conexão.',
    };

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            failure == ReadyFailure.bluetoothOff
                ? 'Ligue o Bluetooth'
                : 'Sem conexão',
            style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
          ),
          const SizedBox(height: 8),
          ErrorMessage(message),
          const SizedBox(height: 16),
          CupertinoButton.filled(
            onPressed: context.read<ReadyToRedeemCubit>().start,
            child: const Text('Tentar de novo'),
          ),
        ],
      ),
    );
  }
}
