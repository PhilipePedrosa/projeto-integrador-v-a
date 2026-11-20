import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/receipt_item.dart';
import 'package:flutter/cupertino.dart';

class ReceiptLine extends StatelessWidget {
  const ReceiptLine(this.item, {this.quantityApart = false, super.key});

  final ReceiptItem item;
  final bool quantityApart;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
    );
    final quantity = '${item.quantity}×';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (quantityApart)
            SizedBox(width: 32, child: Text(quantity, style: secondary)),
          Expanded(
            child: Text(
              quantityApart
                  ? item.description
                  : '$quantity ${item.description}',
            ),
          ),
          const SizedBox(width: 12),
          Text(
            item.isDiscount ? 'Desconto' : '${formatDecimal(item.total)} pts',
            style: item.isDiscount ? secondary : null,
          ),
        ],
      ),
    );
  }
}
