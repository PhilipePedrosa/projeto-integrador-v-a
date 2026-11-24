import 'package:bluetooth_low_energy/bluetooth_low_energy.dart';
import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/synchronizer.dart';
import 'package:conecta/features/access/data/drift_local_cache.dart';
import 'package:conecta/features/access/data/drift_preferences_repository.dart';
import 'package:conecta/features/access/data/http_station_network_verifier.dart';
import 'package:conecta/features/access/data/local_auth_biometric_authenticator.dart';
import 'package:conecta/features/access/data/secure_storage_credential_vault.dart';
import 'package:conecta/features/access/data/supabase_auth_repository.dart';
import 'package:conecta/features/access/data/url_launcher_link_opener.dart';
import 'package:conecta/features/catalog/data/cached_catalog_repository.dart';
import 'package:conecta/features/catalog/data/catalog_local_data_source.dart';
import 'package:conecta/features/catalog/data/catalog_remote_data_source.dart';
import 'package:conecta/features/catalog/data/image_picker_product_image_picker.dart';
import 'package:conecta/features/customer_account/data/cached_profile_repository.dart';
import 'package:conecta/features/customer_account/data/cnpja_lookup.dart';
import 'package:conecta/features/customer_account/data/profile_local_data_source.dart';
import 'package:conecta/features/customer_account/data/profile_remote_data_source.dart';
import 'package:conecta/features/customer_account/data/supabase_customer_repository.dart';
import 'package:conecta/features/customer_account/data/via_cep_lookup.dart';
import 'package:conecta/features/hot_petro_mode/data/supabase_hot_petro_mode_repository.dart';
import 'package:conecta/features/operators/data/supabase_operator_repository.dart';
import 'package:conecta/features/redemption/data/ble_presence_beacon.dart';
import 'package:conecta/features/redemption/data/ble_presence_scanner.dart';
import 'package:conecta/features/redemption/data/permission_handler_redemption_permissions.dart';
import 'package:conecta/features/redemption/data/supabase_operator_access.dart';
import 'package:conecta/features/redemption/data/supabase_redemption_repository.dart';
import 'package:conecta/features/reports/data/document_activity_report_renderer.dart';
import 'package:conecta/features/reports/data/supabase_reports_repository.dart';
import 'package:conecta/features/reports/data/system_report_sharer.dart';
import 'package:conecta/features/sales_import/data/file_selector_sales_sheet_picker.dart';
import 'package:conecta/features/sales_import/data/local_notifications_import_reminder.dart';
import 'package:conecta/features/sales_import/data/spreadsheet_sales_sheet_reader.dart';
import 'package:conecta/features/sales_import/data/supabase_sales_import_repository.dart';
import 'package:conecta/features/wallet/data/cached_wallet_repository.dart';
import 'package:conecta/features/wallet/data/wallet_local_data_source.dart';
import 'package:conecta/features/wallet/data/wallet_remote_data_source.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiquidGlassWidgets.initialize(enablePerformanceMonitor: false);
  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
  );

  final client = Supabase.instance.client;
  final database = LocalDatabase(driftDatabase(name: 'conecta'));
  final preferences = DriftPreferencesRepository(database);
  final authRepository = SupabaseAuthRepository(client);
  final stationNetworkVerifier = HttpStationNetworkVerifier(
    http.Client(),
    key: const String.fromEnvironment('STATION_KEY'),
    host: const String.fromEnvironment('STATION_SERVER_HOST'),
  );
  final dependencies = AppDependencies(
    authRepository: authRepository,
    customerRepository: SupabaseCustomerRepository(client),
    postalCodeLookup: ViaCepLookup(http.Client()),
    cnpjLookup: CnpjaLookup(http.Client()),
    operatorRepository: SupabaseOperatorRepository(client),
    localCache: DriftLocalCache(database),
    credentialVault: const SecureStorageCredentialVault(FlutterSecureStorage()),
    preferencesRepository: preferences,
    linkOpener: const UrlLauncherLinkOpener(),
    stationNetworkVerifier: stationNetworkVerifier,
    biometricAuthenticator: LocalAuthBiometricAuthenticator(
      LocalAuthentication(),
      platform: defaultTargetPlatform,
    ),
    catalogRepository: CachedCatalogRepository(
      CatalogRemoteDataSource(client),
      CatalogLocalDataSource(database),
      Synchronizer(database),
    ),
    productImagePicker: ImagePickerProductImagePicker(ImagePicker()),
    walletRepository: CachedWalletRepository(
      WalletRemoteDataSource(client),
      WalletLocalDataSource(database),
      Synchronizer(database),
    ),
    salesImportRepository: SupabaseSalesImportRepository(client),
    salesSheetPicker: const FileSelectorSalesSheetPicker(),
    salesSheetReader: const SpreadsheetSalesSheetReader(),
    importReminder: LocalNotificationsImportReminder(
      FlutterLocalNotificationsPlugin(),
    ),
    redemptionPermissions: const PermissionHandlerRedemptionPermissions(),
    redemptionRepository: SupabaseRedemptionRepository(client),
    presenceBeacon: BlePresenceBeacon(PeripheralManager()),
    presenceScanner: BlePresenceScanner(CentralManager()),
    operatorAccess: SupabaseOperatorAccess(client, stationNetworkVerifier),
    profileRepository: CachedProfileRepository(
      ProfileRemoteDataSource(client),
      ProfileLocalDataSource(database),
      Synchronizer(database),
    ),
    hotPetroModeRepository: SupabaseHotPetroModeRepository(client),
    reportsRepository: SupabaseReportsRepository(client),
    reportSharer: SystemReportSharer(SharePlus.instance, getTemporaryDirectory),
    activityReportRenderer: const DocumentActivityReportRenderer(),
  );
  final session = await authRepository.currentSession();
  final initialRoute = session == null
      ? Routes.signIn
      : routeAfterSignIn(session);

  runApp(
    RepositoryProvider.value(
      value: dependencies,
      child: ConectaApp(
        initialRoute: initialRoute,
        initialTheme: await preferences.theme(),
      ),
    ),
  );
}
