import 'package:conecta/features/access/domain/biometric_kind.dart';

abstract interface class BiometricAuthenticator {
  Future<BiometricKind?> availableKind();

  Future<bool> authenticate();

  Future<bool> confirmOwner();
}
