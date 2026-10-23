import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/configure_settings.dart';
import 'package:conecta/features/access/domain/link_opener.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SettingsCubit extends Cubit<AppTheme> {
  SettingsCubit({
    required this._configureSettings,
    required this._linkOpener,
    AppTheme initialTheme = AppTheme.automatic,
  }) : super(initialTheme);

  static final developerPage = Uri.parse('https://github.com/philipepedrosa');

  final ConfigureSettings _configureSettings;
  final LinkOpener _linkOpener;

  Future<void> setTheme(AppTheme theme) async {
    emit(theme);
    await _configureSettings.setTheme(theme);
  }

  Future<void> openDeveloperPage() => _linkOpener.open(developerPage);
}
