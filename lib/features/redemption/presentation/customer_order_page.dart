import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:conecta/features/redemption/presentation/customer_order_cubit.dart';
import 'package:conecta/features/redemption/presentation/pairing_label.dart';
import 'package:conecta/features/redemption/presentation/redemption_summary.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CustomerOrderPage extends StatelessWidget {
  const CustomerOrderPage({
    required this.customer,
    required this.onSent,
    required this.onExit,
    super.key,
  });

  final NearbyCustomer customer;
  final void Function(String id, Decimal total) onSent;
  final ValueChanged<String?> onExit;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CustomerOrderCubit, CustomerOrderState>(
      listenWhen: (previous, current) =>
          (previous.sentId != current.sentId && current.sentId != null) ||
          (!previous.exited && current.exited),
      listener: (context, state) => state.exited
          ? onExit(state.exitNotice)
          : onSent(state.sentId!, customer.total),
      builder: (context, state) {
        final cubit = context.read<CustomerOrderCubit>();

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: const ConectaNavigationBar(title: 'Resgatar pontos'),
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(
                  child: PairingLabel(
                    stage: state.stage,
                    text: state.stage == PairingStage.paired
                        ? 'Conectado com ${customer.name}'
                        : 'Conectando com ${customer.name}',
                  ),
                ),
                const SizedBox(height: 16),
                RedemptionSummary(
                  title: 'Pedido de ${customer.name}',
                  message:
                      'Confira os itens com o cliente e envie para a '
                      'confirmação',
                  items: customer.items,
                  total: customer.total,
                  errorMessage: state.errorMessage,
                  actions: [
                    CupertinoButton.filled(
                      onPressed: state.canSend ? cubit.send : null,
                      child: const Text('Enviar ao cliente'),
                    ),
                    const SizedBox(height: 8),
                    CupertinoButton(
                      onPressed: state.isBusy ? null : cubit.cancel,
                      child: Text(
                        'Cancelar resgate',
                        style: TextStyle(
                          color: ConectaTheme.errorColor.resolveFrom(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
