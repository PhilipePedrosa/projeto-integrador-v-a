import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/customer_account/domain/delete_account.dart';
import 'package:conecta/features/customer_account/domain/manage_marketing_consent.dart';
import 'package:conecta/features/customer_account/presentation/marketing_consent_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileEntry extends StatelessWidget {
  const ProfileEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ProfileCubit(
            signOut: SignOut(
              dependencies.authRepository,
              dependencies.credentialVault,
              dependencies.localCache,
            ),
            deleteAccount: DeleteAccount(
              dependencies.customerRepository,
              dependencies.credentialVault,
              dependencies.localCache,
            ),
          ),
        ),
        BlocProvider(
          create: (_) => MarketingConsentCubit(
            manageMarketingConsent: ManageMarketingConsent(
              dependencies.customerRepository,
            ),
          )..load(),
        ),
      ],
      child: ProfilePage(
        onSignedOut: () => Navigator.of(
          context,
          rootNavigator: true,
        ).pushNamedAndRemoveUntil(Routes.signIn, (_) => false),
      ),
    );
  }
}
