import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/redemption/domain/become_visible.dart';
import 'package:conecta/features/redemption/domain/confirm_redemption.dart';
import 'package:conecta/features/redemption/domain/confirmation_result.dart';
import 'package:conecta/features/redemption/domain/follow_pairing.dart';
import 'package:conecta/features/redemption/domain/prepare_redemption.dart';
import 'package:conecta/features/redemption/domain/redemption_cart.dart';
import 'package:conecta/features/redemption/presentation/prepare_redemption_cubit.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_cubit.dart';
import 'package:conecta/features/redemption/presentation/receipt_page.dart';
import 'package:conecta/features/redemption/presentation/redemption_confirmation_cubit.dart';
import 'package:conecta/features/redemption/presentation/redemption_confirmation_view.dart';
import 'package:conecta/features/redemption/presentation/redemption_not_completed_page.dart';
import 'package:conecta/features/redemption/presentation/redemption_preparation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void openCustomerRedemption(
  BuildContext context,
  RedemptionCart order, {
  required VoidCallback onCompleted,
}) {
  final dependencies = context.read<AppDependencies>();
  final navigator = Navigator.of(context, rootNavigator: true);

  navigator.push(
    CupertinoPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => BlocProvider(
        create: (_) => PrepareRedemptionCubit(
          prepareRedemption: PrepareRedemption(
            dependencies.preferencesRepository,
            dependencies.redemptionPermissions,
          ),
        )..load(),
        child: RedemptionPreparation(
          onReady: () async {
            final biometricKind = await dependencies.biometricAuthenticator
                .availableKind();

            await navigator.pushReplacement(
              CupertinoPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => _confirmation(
                  dependencies,
                  navigator,
                  biometricKind,
                  order,
                  onCompleted,
                ),
              ),
            );
          },
          onCancel: navigator.pop,
        ),
      ),
    ),
  );
}

Widget _confirmation(
  AppDependencies dependencies,
  NavigatorState navigator,
  BiometricKind? biometricKind,
  RedemptionCart order,
  VoidCallback onCompleted,
) {
  return MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (_) => ReadyToRedeemCubit(
          becomeVisible: BecomeVisible(
            dependencies.redemptionRepository,
            dependencies.presenceBeacon,
          ),
          followPairing: FollowPairing(dependencies.redemptionRepository),
          order: order,
        )..start(),
      ),
      BlocProvider(
        create: (_) => RedemptionConfirmationCubit(
          confirmRedemption: ConfirmRedemption(
            dependencies.redemptionRepository,
            dependencies.biometricAuthenticator,
          ),
        )..start(),
      ),
    ],
    child: RedemptionConfirmationView(
      biometricKind: biometricKind,
      order: order,
      onClose: navigator.pop,
      onFinished: (result) {
        if (result is Completed) {
          onCompleted();
        }

        navigator.pushReplacement(
          CupertinoPageRoute<void>(
            builder: (_) => switch (result) {
              Completed(:final receipt) => ReceiptPage(
                receipt: receipt,
                onDone: navigator.pop,
              ),
              NotCompleted(:final reason) => RedemptionNotCompletedPage(
                reason: reason,
                forCustomer: true,
                actionLabel: 'Concluir',
                onAction: navigator.pop,
              ),
            },
          ),
        );
      },
    ),
  );
}
