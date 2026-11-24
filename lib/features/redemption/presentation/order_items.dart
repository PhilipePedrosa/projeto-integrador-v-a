import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/redemption/domain/receipt_item.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:decimal/decimal.dart';

List<ReceiptItem> orderItems(RedemptionCart order) {
  return [
    for (final (product, quantity) in order.products)
      ReceiptItem(
        description: product.name,
        quantity: quantity,
        points: product.pointsCost,
      ),
    for (final discount in order.discounts)
      ReceiptItem(
        description:
            'Desconto de ${formatMoney(discount.amount)}, '
            '${discount.fuelName.toLowerCase()}',
        quantity: 1,
        points: Decimal.zero,
      ),
  ];
}
