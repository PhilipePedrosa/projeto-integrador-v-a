import 'package:conecta/features/access/domain/configure_biometrics.dart';
import 'package:conecta/features/access/presentation/biometric_setting_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BiometricSettingCubit extends Cubit<BiometricSettingState> {
  BiometricSettingCubit({required this._configureBiometrics})
    : super(const BiometricSettingState());

  final ConfigureBiometrics _configureBiometrics;

  Future<void> load() async {
    emit(
      BiometricSettingState(
        kind: await _configureBiometrics.availableKind(),
        enabled: await _configureBiometrics.isEnabled(),
      ),
    );
  }

  Future<void> setEnabled({required bool enabled}) async {
    emit(BiometricSettingState(kind: state.kind, enabled: enabled));
    await (enabled
        ? _configureBiometrics.enable()
        : _configureBiometrics.disable());
  }
}
