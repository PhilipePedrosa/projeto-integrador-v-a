import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/biometric_authenticator.dart';
import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/link_opener.dart';
import 'package:conecta/features/access/domain/local_cache.dart';
import 'package:conecta/features/access/domain/preferences_repository.dart';
import 'package:conecta/features/access/domain/station_network_verifier.dart';
import 'package:conecta/features/catalog/domain/catalog_repository.dart';
import 'package:conecta/features/catalog/domain/product_image_picker.dart';
import 'package:conecta/features/customer_account/domain/cnpj_lookup.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';
import 'package:conecta/features/customer_account/domain/postal_code_lookup.dart';
import 'package:conecta/features/customer_account/domain/profile_repository.dart';
import 'package:conecta/features/hot_petro_mode/domain/hot_petro_mode_repository.dart';
import 'package:conecta/features/operators/domain/operator_repository.dart';
import 'package:conecta/features/redemption/domain/operator_access.dart';
import 'package:conecta/features/redemption/domain/presence_beacon.dart';
import 'package:conecta/features/redemption/domain/presence_scanner.dart';
import 'package:conecta/features/redemption/domain/redemption_permissions.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';
import 'package:conecta/features/reports/domain/activity_report_renderer.dart';
import 'package:conecta/features/reports/domain/report_sharer.dart';
import 'package:conecta/features/reports/domain/reports_repository.dart';
import 'package:conecta/features/sales_import/domain/import_reminder.dart';
import 'package:conecta/features/sales_import/domain/sales_import_repository.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet_picker.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet_reader.dart';
import 'package:conecta/features/wallet/domain/wallet_repository.dart';

class AppDependencies {
  const AppDependencies({
    required this.authRepository,
    required this.customerRepository,
    required this.postalCodeLookup,
    required this.cnpjLookup,
    required this.operatorRepository,
    required this.localCache,
    required this.credentialVault,
    required this.preferencesRepository,
    required this.linkOpener,
    required this.stationNetworkVerifier,
    required this.biometricAuthenticator,
    required this.catalogRepository,
    required this.productImagePicker,
    required this.walletRepository,
    required this.salesImportRepository,
    required this.salesSheetPicker,
    required this.salesSheetReader,
    required this.importReminder,
    required this.redemptionPermissions,
    required this.redemptionRepository,
    required this.presenceBeacon,
    required this.presenceScanner,
    required this.operatorAccess,
    required this.profileRepository,
    required this.hotPetroModeRepository,
    required this.reportsRepository,
    required this.reportSharer,
    required this.activityReportRenderer,
  });

  final AuthRepository authRepository;
  final CustomerRepository customerRepository;
  final PostalCodeLookup postalCodeLookup;
  final CnpjLookup cnpjLookup;
  final OperatorRepository operatorRepository;
  final LocalCache localCache;
  final CredentialVault credentialVault;
  final PreferencesRepository preferencesRepository;
  final LinkOpener linkOpener;
  final StationNetworkVerifier stationNetworkVerifier;
  final BiometricAuthenticator biometricAuthenticator;
  final CatalogRepository catalogRepository;
  final ProductImagePicker productImagePicker;
  final WalletRepository walletRepository;
  final SalesImportRepository salesImportRepository;
  final SalesSheetPicker salesSheetPicker;
  final SalesSheetReader salesSheetReader;
  final ImportReminder importReminder;
  final RedemptionPermissions redemptionPermissions;
  final RedemptionRepository redemptionRepository;
  final PresenceBeacon presenceBeacon;
  final PresenceScanner presenceScanner;
  final OperatorAccess operatorAccess;
  final ProfileRepository profileRepository;
  final HotPetroModeRepository hotPetroModeRepository;
  final ReportsRepository reportsRepository;
  final ReportSharer reportSharer;
  final ActivityReportRenderer activityReportRenderer;
}
