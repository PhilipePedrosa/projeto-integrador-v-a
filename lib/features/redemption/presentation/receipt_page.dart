import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/receipt.dart';
import 'package:conecta/features/redemption/presentation/receipt_lines.dart';
import 'package:flutter/cupertino.dart';

class ReceiptPage extends StatelessWidget {
  const ReceiptPage({required this.receipt, required this.onDone, super.key});

  final Receipt receipt;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
    );
    final completedAt = receipt.completedAt.toLocal();

    return PopScope(
      canPop: false,
      child: CupertinoPageScaffold(
        backgroundColor: CupertinoColors.systemGroupedBackground,
        navigationBar: const ConectaNavigationBar(
          automaticallyImplyLeading: false,
          title: 'Resgate concluído',
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: CupertinoColors.secondarySystemGroupedBackground
                            .resolveFrom(context),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: CupertinoTheme.of(context).primaryColor,
                              ),
                              child: Icon(
                                CupertinoIcons.checkmark_alt,
                                color: CupertinoTheme.of(context)
                                    .primaryContrastingColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Comprovante de resgate',
                            textAlign: TextAlign.center,
                            style: CupertinoTheme.of(context)
                                .textTheme
                                .navTitleTextStyle
                                .copyWith(fontSize: 22),
                          ),
                          Text(
                            'Nº ${'${receipt.number}'.padLeft(6, '0')}',
                            textAlign: TextAlign.center,
                            style: secondary,
                          ),
                          const SizedBox(height: 16),
                          _Field(
                            label: 'Data',
                            value:
                                '${formatDate(completedAt)}, '
                                '${formatTime(completedAt)}',
                          ),
                          _Field(label: 'Cliente', value: receipt.customerName),
                          _Field(
                            label: 'Operador',
                            value: receipt.operatorName,
                          ),
                          const SizedBox(height: 12),
                          for (final item in receipt.items) ReceiptLine(item),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const Spacer(),
                              Text(
                                '${formatDecimal(receipt.total)} pts',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                CupertinoButton.filled(
                  onPressed: onDone,
                  child: const Text('Concluir'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: ConectaTheme.secondaryTextColor.resolveFrom(context),
            ),
          ),
          const Spacer(),
          Text(value),
        ],
      ),
    );
  }
}
