import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:flutter/foundation.dart';

@immutable
class BiometricSettingState {
  const BiometricSettingState({this.kind, this.enabled = false});

  final BiometricKind? kind;
  final bool enabled;
}
