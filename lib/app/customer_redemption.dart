import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/features/redemption/domain/become_visible.dart';
import 'package:conecta/features/redemption/domain/prepare_redemption.dart';
import 'package:conecta/features/redemption/presentation/prepare_redemption_cubit.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_cubit.dart';
import 'package:conecta/features/redemption/presentation/ready_to_redeem_page.dart';
import 'package:conecta/features/redemption/presentation/redemption_preparation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void openCustomerRedemption(BuildContext context) {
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
          onReady: () => navigator.pushReplacement(
            CupertinoPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => BlocProvider(
                create: (_) => ReadyToRedeemCubit(
                  becomeVisible: BecomeVisible(
                    dependencies.redemptionRepository,
                    dependencies.presenceBeacon,
                  ),
                )..start(),
                child: ReadyToRedeemPage(onClose: navigator.pop),
              ),
            ),
          ),
          onCancel: navigator.pop,
        ),
      ),
    ),
  );
}
