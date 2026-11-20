import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/redemption/presentation/receipt_lines.dart';
import 'package:conecta/features/redemption/presentation/redemption_confirmation_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConfirmRedemptionSheet extends StatelessWidget {
  const ConfirmRedemptionSheet({required this.biometricKind, super.key});

  final BiometricKind? biometricKind;

  String get _confirmLabel => switch (biometricKind) {
    BiometricKind.faceId => 'Confirmar com Face ID',
    BiometricKind.touchId => 'Confirmar com Touch ID',
    BiometricKind.deviceBiometrics || null => 'Confirmar com biometria',
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RedemptionConfirmationCubit>().state;
    final cubit = context.read<RedemptionConfirmationCubit>();
    final request = state.request!;
    final secondary = ConectaTheme.secondaryTextColor.resolveFrom(context);
    final card = CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
      context,
    );

    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      decoration: BoxDecoration(
        color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
        borderRadius: BorderRadius.circular(24),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Confirmar resgate',
              textAlign: TextAlign.center,
              style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
            ),
            Text(
              '${request.operatorName} solicitou um resgate',
              textAlign: TextAlign.center,
              style: TextStyle(color: secondary),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  for (final item in request.items)
                    ReceiptLine(item, quantityApart: true),
                  _Total(
                    label: 'Total',
                    value: '${formatDecimal(request.total)} pts',
                    bold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _Total(
                label: 'Saldo após o resgate',
                value: '${formatDecimal(request.balanceAfter)} pts',
              ),
            ),
            if (biometricKind == null)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: ErrorMessage(
                  'Ative a biometria do aparelho para confirmar o resgate.',
                ),
              ),
            if (state.errorMessage case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ErrorMessage(error),
              ),
            const SizedBox(height: 12),
            CupertinoButton.filled(
              onPressed: biometricKind == null || state.isBusy
                  ? null
                  : cubit.confirm,
              child: Text(_confirmLabel),
            ),
            const SizedBox(height: 8),
            CupertinoButton(
              onPressed: state.isBusy ? null : cubit.refuse,
              child: Text(
                'Recusar',
                style: TextStyle(
                  color: ConectaTheme.errorColor.resolveFrom(context),
                ),
              ),
            ),
          ],
        ),
      ),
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
