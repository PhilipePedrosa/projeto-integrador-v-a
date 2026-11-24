import 'package:conecta/features/access/domain/biometric_authenticator.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

class LocalAuthBiometricAuthenticator implements BiometricAuthenticator {
  const LocalAuthBiometricAuthenticator(
    this._localAuth, {
    required this._platform,
  });

  static const _reason = 'Confirme a sua identidade para entrar no Conecta.';
  static const _ownerReason = 'Confirme o resgate no Conecta.';

  final LocalAuthentication _localAuth;
  final TargetPlatform _platform;

  @override
  Future<BiometricKind?> availableKind() async {
    if (!await _localAuth.canCheckBiometrics) {
      return null;
    }

    final enrolled = await _localAuth.getAvailableBiometrics();

    if (enrolled.isEmpty) {
      return null;
    }

    if (_platform != TargetPlatform.iOS) {
      return BiometricKind.deviceBiometrics;
    }

    return enrolled.contains(BiometricType.face)
        ? BiometricKind.faceId
        : BiometricKind.touchId;
  }

  @override
  Future<bool> authenticate() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: _reason,
        biometricOnly: true,
      );
    } on LocalAuthException {
      return false;
    }
  }

  @override
  Future<bool> confirmOwner() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: _ownerReason,
        biometricOnly: false,
      );
    } on LocalAuthException {
      return false;
    }
  }
}
