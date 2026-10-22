import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/preferences_repository.dart';

class DriftPreferencesRepository implements PreferencesRepository {
  const DriftPreferencesRepository(this._database);

  static const _themeKey = 'theme';

  final LocalDatabase _database;

  @override
  Future<AppTheme> theme() async {
    final row =
        await (_database.select(_database.preferences)
              ..where((preference) => preference.key.equals(_themeKey)))
            .getSingleOrNull();

    return AppTheme.values.asNameMap()[row?.value] ?? AppTheme.automatic;
  }

  @override
  Future<void> setTheme(AppTheme theme) async {
    await _database
        .into(_database.preferences)
        .insertOnConflictUpdate(
          PreferencesCompanion.insert(key: _themeKey, value: theme.name),
        );
  }
}
