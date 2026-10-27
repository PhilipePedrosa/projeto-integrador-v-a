import 'package:conecta/features/access/domain/biometric_kind.dart';

String biometricName(BiometricKind kind) {
  return switch (kind) {
    BiometricKind.faceId => 'Face ID',
    BiometricKind.touchId => 'Touch ID',
    BiometricKind.deviceBiometrics => 'a biometria',
  };
}
