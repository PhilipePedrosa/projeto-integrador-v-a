import 'package:conecta/features/access/domain/app_theme.dart';

abstract interface class PreferencesRepository {
  Future<AppTheme> theme();

  Future<void> setTheme(AppTheme theme);
}
