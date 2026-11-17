import 'package:conecta/features/redemption/domain/permission_state.dart';

abstract interface class RedemptionPermissions {
  Future<PermissionState> check();

  Future<PermissionState> request();

  Future<void> openSettings();
}
