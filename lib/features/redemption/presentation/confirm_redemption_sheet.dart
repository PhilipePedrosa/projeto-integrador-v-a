import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/redemption/presentation/redemption_confirmation_cubit.dart';
import 'package:conecta/features/redemption/presentation/redemption_summary.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConfirmRedemptionSheet extends StatelessWidget {
  const ConfirmRedemptionSheet({required this.biometricKind, super.key});

  final BiometricKind? biometricKind;

  String get _confirmLabel => switch (biometricKind) {
    BiometricKind.faceId => 'Confirmar com Face ID',
    BiometricKind.touchId => 'Confirmar com Touch ID',
    BiometricKind.deviceBiometrics => 'Confirmar com a biometria',
    null => 'Confirmar com o código do aparelho',
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RedemptionConfirmationCubit>().state;
    final cubit = context.read<RedemptionConfirmationCubit>();
    final request = state.request!;

    return Container(
      margin: const EdgeInsets.all(8),
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      decoration: BoxDecoration(
        color: CupertinoColors.systemGroupedBackground.resolveFrom(context),
        borderRadius: BorderRadius.circular(24),
      ),
      child: SafeArea(
        top: false,
        child: RedemptionSummary(
          title: 'Confirmar resgate',
          message: '${request.operatorName} vai entregar os itens abaixo',
          items: request.items,
          total: request.total,
          balanceAfter: request.balanceAfter,
          errorMessage: state.errorMessage,
          actions: [
            CupertinoButton.filled(
              onPressed: state.isBusy ? null : cubit.confirm,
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
