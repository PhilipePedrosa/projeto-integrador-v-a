import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/receipt_item.dart';
import 'package:conecta/features/redemption/presentation/receipt_lines.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';

class RedemptionSummary extends StatelessWidget {
  const RedemptionSummary({
    required this.title,
    required this.message,
    required this.items,
    required this.total,
    required this.actions,
    this.balanceAfter,
    this.errorMessage,
    super.key,
  });

  final String title;
  final String message;
  final List<ReceiptItem> items;
  final Decimal total;
  final Decimal? balanceAfter;
  final String? errorMessage;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final secondary = ConectaTheme.secondaryTextColor.resolveFrom(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
        ),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: secondary),
        ),
        const SizedBox(height: 12),
        _Card(
          child: Column(
            children: [
              for (final item in items) ReceiptLine(item, quantityApart: true),
              _Total(
                label: 'Total',
                value: '${formatDecimal(total)} pts',
                bold: true,
              ),
            ],
          ),
        ),
        if (balanceAfter case final balance?) ...[
          const SizedBox(height: 12),
          _Card(
            child: _Total(
              label: 'Saldo após o resgate',
              value: '${formatDecimal(balance)} pts',
            ),
          ),
        ],
        if (errorMessage case final error?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ErrorMessage(error),
          ),
        const SizedBox(height: 12),
        ...actions,
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontWeight: bold ? FontWeight.bold : null);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(label, style: style),
          const Spacer(),
          Text(value, style: style),
        ],
      ),
    );
  }
}
