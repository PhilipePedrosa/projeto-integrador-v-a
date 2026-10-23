import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/configure_settings.dart';
import 'package:conecta/features/access/presentation/settings_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  late FakePreferencesRepository preferences;
  late FakeLinkOpener linkOpener;

  SettingsCubit cubit({AppTheme initialTheme = AppTheme.automatic}) {
    preferences = FakePreferencesRepository();
    linkOpener = FakeLinkOpener();

    return SettingsCubit(
      configureSettings: ConfigureSettings(preferences),
      linkOpener: linkOpener,
      initialTheme: initialTheme,
    );
  }

  test('starts with the theme it receives', () {
    expect(cubit(initialTheme: AppTheme.light).state, AppTheme.light);
  });

  test('applies and keeps the chosen theme (criterion 1)', () async {
    final settings = cubit();

    await settings.setTheme(AppTheme.dark);

    expect(settings.state, AppTheme.dark);
    expect(preferences.stored, AppTheme.dark);
  });

  test('opens the developer page on GitHub (RF49)', () async {
    await cubit().openDeveloperPage();

    expect(linkOpener.opened, [Uri.parse('https://github.com/philipepedrosa')]);
  });
}
