import 'package:conecta/app/admin_registration_entry.dart';
import 'package:conecta/app/admin_tab_bar.dart';
import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/attendant_tab_bar.dart';
import 'package:conecta/app/change_password_entry.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/hot_petro_mode_entry.dart';
import 'package:conecta/app/operator_sign_in_entry.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/app/sign_in_entry.dart';
import 'package:conecta/app/sign_up_entry.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/configure_biometrics.dart';
import 'package:conecta/features/access/domain/configure_settings.dart';
import 'package:conecta/features/access/presentation/biometric_setting_cubit.dart';
import 'package:conecta/features/access/presentation/settings_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConectaApp extends StatelessWidget {
  const ConectaApp({
    required this.initialRoute,
    this.initialTheme = AppTheme.automatic,
    super.key,
  });

  final String initialRoute;
  final AppTheme initialTheme;

  @override
  Widget build(BuildContext context) {
    final dependencies = context.read<AppDependencies>();

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => SettingsCubit(
            configureSettings: ConfigureSettings(
              dependencies.preferencesRepository,
            ),
            linkOpener: dependencies.linkOpener,
            initialTheme: initialTheme,
          ),
        ),
        BlocProvider(
          create: (_) => BiometricSettingCubit(
            configureBiometrics: ConfigureBiometrics(
              dependencies.preferencesRepository,
              dependencies.credentialVault,
              dependencies.biometricAuthenticator,
            ),
          ),
        ),
      ],
      child: CupertinoApp(
        title: 'Conecta',
        debugShowCheckedModeBanner: false,
        builder: (context, child) => CupertinoTheme(
          data: ConectaTheme.forBrightness(_brightness(context)),
          child: Builder(
            builder: (context) => DefaultTextStyle(
              style: CupertinoTheme.of(context).textTheme.textStyle,
              child: child!,
            ),
          ),
        ),
        initialRoute: initialRoute,
        routes: {
          Routes.signIn: (_) => const SignInEntry(),
          Routes.signUp: (_) => const SignUpEntry(),
          Routes.operatorSignIn: (_) => const OperatorSignInEntry(),
          Routes.customerHome: (_) => const CustomerTabBar(),
          Routes.adminHome: (_) => const AdminTabBar(),
          Routes.attendantHome: (_) => const AttendantTabBar(),
          Routes.systemHome: (_) => const AdminRegistrationEntry(),
          Routes.changePassword: (_) => const ChangePasswordEntry(),
          Routes.hotPetroMode: (_) => const HotPetroModeEntry(),
        },
      ),
    );
  }

  static Brightness _brightness(BuildContext context) {
    return switch (context.watch<SettingsCubit>().state) {
      AppTheme.light => Brightness.light,
      AppTheme.dark => Brightness.dark,
      AppTheme.automatic => MediaQuery.platformBrightnessOf(context),
    };
  }
}
