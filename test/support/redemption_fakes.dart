import 'package:conecta/features/redemption/domain/permission_state.dart';
import 'package:conecta/features/redemption/domain/redemption_permissions.dart';

class FakeRedemptionPermissions implements RedemptionPermissions {
  FakeRedemptionPermissions({
    this.state = PermissionState.granted,
    this.answer = PermissionState.granted,
  });

  PermissionState state;
  PermissionState answer;
  var requests = 0;
  var settingsOpened = 0;

  @override
  Future<PermissionState> check() async => state;

  @override
  Future<PermissionState> request() async {
    requests++;

    return state = answer;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;
}
