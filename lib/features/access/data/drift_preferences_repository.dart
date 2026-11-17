import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/preferences_repository.dart';

class DriftPreferencesRepository implements PreferencesRepository {
  const DriftPreferencesRepository(this._database);

  static const _themeKey = 'theme';
  static const _biometricsKey = 'biometrics';
  static const _tutorialKey = 'redemptionTutorial';
  static const _seen = 'seen';

  final LocalDatabase _database;

  @override
  Future<AppTheme> theme() async {
    final value = await _read(_themeKey);

    return AppTheme.values.asNameMap()[value] ?? AppTheme.automatic;
  }

  @override
  Future<void> setTheme(AppTheme theme) => _write(_themeKey, theme.name);

  @override
  Future<BiometricPreference> biometricPreference() async {
    final value = await _read(_biometricsKey);

    return BiometricPreference.values.asNameMap()[value] ??
        BiometricPreference.notOffered;
  }

  @override
  Future<void> setBiometricPreference(BiometricPreference preference) {
    return _write(_biometricsKey, preference.name);
  }

  @override
  Future<bool> redemptionTutorialSeen() async {
    return await _read(_tutorialKey) == _seen;
  }

  @override
  Future<void> markRedemptionTutorialSeen() => _write(_tutorialKey, _seen);

  Future<String?> _read(String key) async {
    final row = await (_database.select(
      _database.preferences,
    )..where((preference) => preference.key.equals(key))).getSingleOrNull();

    return row?.value;
  }

  Future<void> _write(String key, String value) async {
    await _database
        .into(_database.preferences)
        .insertOnConflictUpdate(
          PreferencesCompanion.insert(key: key, value: value),
        );
  }
}
