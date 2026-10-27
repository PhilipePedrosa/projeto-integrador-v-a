import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/remember_login.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:conecta/features/access/presentation/biometric_offer.dart';
import 'package:flutter/cupertino.dart';

Future<void> openHomeAfterSignIn(
  BuildContext context,
  AppDependencies dependencies,
  Session session,
  StoredLogin? login,
) async {
  final navigator = Navigator.of(context);

  if (login != null) {
    await offerBiometrics(
      context,
      RememberLogin(
        dependencies.preferencesRepository,
        dependencies.credentialVault,
        dependencies.biometricAuthenticator,
      ),
      login,
    );
  }

  await navigator.pushNamedAndRemoveUntil(
    routeAfterSignIn(session),
    (_) => false,
  );
}
