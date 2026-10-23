import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/preferences_repository.dart';

class ConfigureSettings {
  const ConfigureSettings(this._preferences);

  final PreferencesRepository _preferences;

  Future<AppTheme> theme() => _preferences.theme();

  Future<void> setTheme(AppTheme theme) => _preferences.setTheme(theme);
}
