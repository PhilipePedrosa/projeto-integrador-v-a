import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/presentation/customer_order_cubit.dart';
import 'package:conecta/features/redemption/presentation/redemption_summary.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CustomerOrderPage extends StatelessWidget {
  const CustomerOrderPage({
    required this.customer,
    required this.onSent,
    super.key,
  });

  final NearbyCustomer customer;
  final void Function(String id, Decimal total) onSent;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CustomerOrderCubit, CustomerOrderState>(
      listenWhen: (previous, current) =>
          previous.sentId != current.sentId && current.sentId != null,
      listener: (context, state) => onSent(state.sentId!, customer.total),
      builder: (context, state) => CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground,
        navigationBar: const ConectaNavigationBar(title: 'Resgatar pontos'),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              RedemptionSummary(
                title: 'Pedido de ${customer.name}',
                message:
                    'Confira os itens com o cliente e envie para a confirmação',
                items: customer.items,
                total: customer.total,
                errorMessage: state.errorMessage,
                actions: [
                  CupertinoButton.filled(
                    onPressed: state.isBusy
                        ? null
                        : context.read<CustomerOrderCubit>().send,
                    child: const Text('Enviar ao cliente'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
