import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/presentation/confirm_redemption_sheet.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_page.dart';
import 'package:conecta/features/redemption/presentation/redemption_confirmation_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RedemptionConfirmationView extends StatelessWidget {
  const RedemptionConfirmationView({
    required this.biometricKind,
    required this.order,
    required this.onClose,
    required this.onFinished,
    super.key,
  });

  final BiometricKind? biometricKind;
  final RedemptionCart order;
  final VoidCallback onClose;
  final ValueChanged<ConfirmationResult> onFinished;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<
      RedemptionConfirmationCubit,
      RedemptionConfirmationState
    >(
      listenWhen: (previous, current) =>
          previous.result == null && current.result != null,
      listener: (context, state) => onFinished(state.result!),
      builder: (context, state) => Stack(
        children: [
          ReadyToRedeemPage(order: order, onClose: onClose),
          if (state.request != null && state.result == null) ...[
            const ModalBarrier(dismissible: false, color: Color(0x66000000)),
            Align(
              alignment: Alignment.bottomCenter,
              child: ConfirmRedemptionSheet(biometricKind: biometricKind),
            ),
          ],
        ],
      ),
    );
  }
}
