import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/configure_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  late FakePreferencesRepository preferences;
  late ConfigureSettings settings;

  setUp(() {
    preferences = FakePreferencesRepository();
    settings = ConfigureSettings(preferences);
  });

  test('starts with the automatic theme (RF47)', () async {
    expect(await settings.theme(), AppTheme.automatic);
  });

  test('keeps the chosen theme', () async {
    await settings.setTheme(AppTheme.dark);

    expect(await settings.theme(), AppTheme.dark);
  });
}
