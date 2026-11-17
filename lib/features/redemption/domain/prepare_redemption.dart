import 'package:conecta/features/access/domain/preferences_repository.dart';
import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/redemption_permissions.dart';
import 'package:conecta/features/redemption/domain/redemption_step.dart';

class PrepareRedemption {
  const PrepareRedemption(this._preferences, this._permissions);

  final PreferencesRepository _preferences;
  final RedemptionPermissions _permissions;

  Future<RedemptionStep> nextStep() async {
    if (!await _preferences.redemptionTutorialSeen()) {
      return RedemptionStep.tutorial;
    }

    return _stepFor(await _permissions.check());
  }

  Future<RedemptionStep> finishTutorial() async {
    await _preferences.markRedemptionTutorialSeen();

    return nextStep();
  }

  Future<RedemptionStep> requestPermission() async {
    return _stepFor(await _permissions.request());
  }

  Future<void> openSettings() => _permissions.openSettings();

  static RedemptionStep _stepFor(PermissionState state) {
    return switch (state) {
      PermissionState.granted => RedemptionStep.ready,
      PermissionState.requestable => RedemptionStep.permissionRequest,
      PermissionState.permanentlyDenied => RedemptionStep.permissionDenied,
    };
  }
}
