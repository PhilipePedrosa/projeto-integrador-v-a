import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/features/access/data/drift_preferences_repository.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late LocalDatabase database;
  late DriftPreferencesRepository repository;

  setUp(() {
    database = LocalDatabase(NativeDatabase.memory());
    repository = DriftPreferencesRepository(database);
  });

  tearDown(() => database.close());

  test('reads the automatic theme when nothing was chosen', () async {
    expect(await repository.theme(), AppTheme.automatic);
  });

  test('stores the theme in the preferences table (sd43)', () async {
    await repository.setTheme(AppTheme.dark);
    await repository.setTheme(AppTheme.light);

    final rows = await database.select(database.preferences).get();

    expect(rows.map((row) => (row.key, row.value)), [('theme', 'light')]);
    expect(await repository.theme(), AppTheme.light);
  });

  test('reads an unknown stored value as the automatic theme', () async {
    await database
        .into(database.preferences)
        .insert(PreferencesCompanion.insert(key: 'theme', value: 'sepia'));

    expect(await repository.theme(), AppTheme.automatic);
  });

  group('biometrics', () {
    test('reads the biometrics as never offered at first', () async {
      expect(
        await repository.biometricPreference(),
        BiometricPreference.notOffered,
      );
    });

    test('stores the choice of the biometrics in the preferences table '
        '(sd06)', () async {
      await repository.setBiometricPreference(BiometricPreference.enabled);
      await repository.setTheme(AppTheme.dark);

      final rows = await database.select(database.preferences).get();

      expect(
        rows.map((row) => (row.key, row.value)),
        containsAll([('biometrics', 'enabled'), ('theme', 'dark')]),
      );
      expect(
        await repository.biometricPreference(),
        BiometricPreference.enabled,
      );
    });

    test('reads an unknown stored value as never offered', () async {
      await database
          .into(database.preferences)
          .insert(
            PreferencesCompanion.insert(key: 'biometrics', value: 'maybe'),
          );

      expect(
        await repository.biometricPreference(),
        BiometricPreference.notOffered,
      );
    });
  });

  group('redemption tutorial', () {
    test('reads the tutorial as not seen at first (RF33)', () async {
      expect(await repository.redemptionTutorialSeen(), isFalse);
    });

    test('stores that the tutorial was seen in the preferences table '
        '(sd17)', () async {
      await repository.markRedemptionTutorialSeen();

      final rows = await database.select(database.preferences).get();

      expect(rows.map((row) => (row.key, row.value)), [
        ('redemptionTutorial', 'seen'),
      ]);
      expect(await repository.redemptionTutorialSeen(), isTrue);
    });
  });
}
