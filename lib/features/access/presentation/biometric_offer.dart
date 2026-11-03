import 'package:conecta/core/presentation/components/confirmation_dialog.dart';
import 'package:conecta/features/access/domain/remember_login.dart';
import 'package:conecta/features/access/domain/stored_login.dart';
import 'package:conecta/features/access/presentation/biometric_names.dart';
import 'package:flutter/cupertino.dart';

Future<void> offerBiometrics(
  BuildContext context,
  RememberLogin remember,
  StoredLogin login,
) async {
  final kind = await remember.offer();

  if (kind == null || !context.mounted) {
    await remember.refresh(login);

    return;
  }

  final accepted = await showConfirmation(
    context,
    title: 'Entrar com ${biometricName(kind)}?',
    content: 'Nas próximas vezes, você pode entrar sem digitar a senha.',
    cancelLabel: 'Agora não',
    confirmLabel: 'Usar',
  );

  await (accepted ? remember.accept(login) : remember.decline());
}
