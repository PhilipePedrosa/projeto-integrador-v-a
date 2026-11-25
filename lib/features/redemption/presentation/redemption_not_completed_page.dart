import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';

class RedemptionNotCompletedPage extends StatelessWidget {
  const RedemptionNotCompletedPage({
    required this.reason,
    required this.actionLabel,
    required this.onAction,
    this.forCustomer = false,
    super.key,
  });

  static const _messages = {
    'insufficient_points':
        'O saldo de pontos é insuficiente para os itens escolhidos.',
    'expired_discount': 'Um desconto escolhido venceu.',
    'refused': 'O cliente recusou o resgate.',
    'cancelled': 'O operador cancelou o resgate.',
  };

  final String? reason;
  final String actionLabel;
  final VoidCallback onAction;
  final bool forCustomer;

  String get _message {
    if (forCustomer && reason == 'refused') {
      return 'Você recusou o resgate.';
    }

    return _messages[reason] ?? 'O resgate não pôde ser concluído.';
  }

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
    );

    return PopScope(
      canPop: false,
      child: CupertinoPageScaffold(
        navigationBar: const ConectaNavigationBar(
          automaticallyImplyLeading: false,
          title: 'Resgatar pontos',
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Center(
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: CupertinoColors.systemGrey5.resolveFrom(context),
                    ),
                    child: Icon(
                      CupertinoIcons.xmark,
                      size: 32,
                      color: ConectaTheme.errorColor.resolveFrom(context),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Resgate não concluído',
                  textAlign: TextAlign.center,
                  style: CupertinoTheme.of(context)
                      .textTheme
                      .navLargeTitleTextStyle
                      .copyWith(fontSize: 26),
                ),
                const SizedBox(height: 16),
                Text(_message, style: secondary),
                const SizedBox(height: 16),
                Text('Nada foi debitado.', style: secondary),
                const Spacer(),
                CupertinoButton.filled(
                  onPressed: onAction,
                  child: Text(actionLabel),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
