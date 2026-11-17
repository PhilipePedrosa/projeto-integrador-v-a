import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';

abstract interface class PreferencesRepository {
  Future<AppTheme> theme();

  Future<void> setTheme(AppTheme theme);

  Future<BiometricPreference> biometricPreference();

  Future<void> setBiometricPreference(BiometricPreference preference);

  Future<bool> redemptionTutorialSeen();

  Future<void> markRedemptionTutorialSeen();
}
