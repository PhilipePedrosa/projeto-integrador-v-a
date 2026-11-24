import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/components/initials_avatar.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/customer_discount.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/presentation/redemption_items_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RedemptionItemsPage extends StatelessWidget {
  const RedemptionItemsPage({
    required this.customer,
    required this.onSent,
    super.key,
  });

  final NearbyCustomer customer;
  final void Function(String id, Decimal total) onSent;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RedemptionItemsCubit, RedemptionItemsState>(
      listenWhen: (previous, current) =>
          previous.sentId != current.sentId && current.sentId != null,
      listener: (context, state) => onSent(state.sentId!, state.cart.total),
      builder: (context, state) {
        final cubit = context.read<RedemptionItemsCubit>();

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: const CupertinoNavigationBar(
            previousPageTitle: 'Clientes',
            middle: Text('Resgatar pontos'),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Row(
                          children: [
                            InitialsAvatar(customer.name, size: 48),
                            const SizedBox(width: 12),
                            Text(
                              customer.name,
                              style: CupertinoTheme.of(context)
                                  .textTheme
                                  .navTitleTextStyle,
                            ),
                          ],
                        ),
                      ),
                      if (customer.discounts.isNotEmpty)
                        CupertinoListSection.insetGrouped(
                          header: const Text('Descontos do cliente'),
                          children: [
                            for (final discount in customer.discounts)
                              _DiscountRow(
                                discount: discount,
                                chosen: state.cart.discounts.contains(discount),
                                onTap: () => cubit.toggle(discount),
                              ),
                          ],
                        ),
                      CupertinoListSection.insetGrouped(
                        header: const Text('Produtos'),
                        children: [
                          for (final product in state.products)
                            _ProductRow(
                              product: product,
                              quantity: state.cart.quantityOf(product),
                              onChange: (change) =>
                                  cubit.changeQuantity(product, change),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (state.errorMessage case final error?) ErrorMessage(error),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Total',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          Text(
                            '${formatDecimal(state.cart.total)} pts',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: CupertinoButton.filled(
                          onPressed: state.cart.isEmpty || state.isBusy
                              ? null
                              : cubit.send,
                          child: const Text('Enviar ao cliente'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

const _chosenText = Color(0xFF3A2E05);

BoxDecoration _chosenBackground() {
  return const BoxDecoration(
    gradient: LinearGradient(
      colors: [BrandColors.yellow, BrandColors.yellow, BrandColors.green],
      stops: [0, 0.7, 1],
    ),
  );
}

class _DiscountRow extends StatelessWidget {
  const _DiscountRow({
    required this.discount,
    required this.chosen,
    required this.onTap,
  });

  final CustomerDiscount discount;
  final bool chosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final secondary = chosen
        ? _chosenText
        : ConectaTheme.secondaryTextColor.resolveFrom(context);

    return Semantics(
      selected: chosen,
      child: Container(
        decoration: chosen ? _chosenBackground() : null,
        child: CupertinoListTile(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 14, 12),
          backgroundColor: chosen ? const Color(0x00000000) : null,
          title: Text(
            'Desconto de ${formatMoney(discount.amount)}',
            style: TextStyle(
              color: chosen ? _chosenText : null,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            '${discount.fuelName}, válido até '
            '${formatDate(discount.validUntil.toLocal())}',
            style: TextStyle(color: secondary),
          ),
          trailing: chosen
              ? const Icon(
                  CupertinoIcons.checkmark_alt,
                  color: CupertinoColors.white,
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.product,
    required this.quantity,
    required this.onChange,
  });

  final Product product;
  final int quantity;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    final chosen = quantity > 0;
    final secondary = chosen
        ? _chosenText
        : ConectaTheme.secondaryTextColor.resolveFrom(context);

    return Container(
      decoration: chosen ? _chosenBackground() : null,
      padding: const EdgeInsetsDirectional.fromSTEB(20, 6, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: TextStyle(
                    color: chosen
                        ? _chosenText
                        : CupertinoColors.label.resolveFrom(context),
                    fontWeight: chosen ? FontWeight.w600 : null,
                  ),
                ),
                Text(
                  '${formatDecimal(product.pointsCost)} pts',
                  style: TextStyle(color: secondary, fontSize: 13),
                ),
              ],
            ),
          ),
          _StepButton(
            icon: CupertinoIcons.minus_circle,
            label: 'Menos 1 ${product.name}',
            color: chosen
                ? _chosenText
                : ConectaTheme.secondaryTextColor.resolveFrom(context),
            onPressed: chosen ? () => onChange(-1) : null,
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: chosen
                    ? CupertinoColors.white
                    : CupertinoColors.label.resolveFrom(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _StepButton(
            icon: CupertinoIcons.plus_circle,
            label: 'Mais 1 ${product.name}',
            color: chosen
                ? CupertinoColors.white
                : CupertinoTheme.of(context).primaryColor,
            onPressed: () => onChange(1),
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size.square(48),
      onPressed: onPressed,
      child: Icon(icon, color: color, size: 30, semanticLabel: label),
    );
  }
}
