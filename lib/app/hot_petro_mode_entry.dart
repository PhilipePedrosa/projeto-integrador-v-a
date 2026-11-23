import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/operator_redemption.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/hot_petro_mode/domain/watch_todays_redemptions.dart';
import 'package:conecta/features/hot_petro_mode/presentation/hot_petro_mode_cubit.dart';
import 'package:conecta/features/hot_petro_mode/presentation/hot_petro_mode_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HotPetroModeEntry extends StatelessWidget {
  const HotPetroModeEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return BlocProvider(
      create: (_) => HotPetroModeCubit(
        watchTodaysRedemptions: WatchTodaysRedemptions(
          dependencies.hotPetroModeRepository,
        ),
      )..start(),
      child: HotPetroModePage(
        onRedeem: () => openOperatorRedemption(context),
        onLeave: () => _leave(context, dependencies),
      ),
    );
  }

  static Future<void> _leave(
    BuildContext context,
    AppDependencies dependencies,
  ) async {
    final navigator = Navigator.of(context);

    await SignOut(
      dependencies.authRepository,
      dependencies.credentialVault,
      dependencies.localCache,
    ).execute();
    await navigator.pushNamedAndRemoveUntil(Routes.signIn, (_) => false);
  }
}
