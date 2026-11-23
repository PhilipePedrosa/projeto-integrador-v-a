import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/features/access/domain/station_network_verifier.dart';
import 'package:conecta/features/reports/data/document_activity_report_renderer.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'access_fakes.dart';
import 'catalog_fakes.dart';
import 'customer_account_fakes.dart';
import 'hot_petro_mode_fakes.dart';
import 'operators_fakes.dart';
import 'redemption_fakes.dart';
import 'reports_fakes.dart';
import 'sales_import_fakes.dart';
import 'wallet_fakes.dart';

AppDependencies fakeDependencies({
  FakeAuthRepository? authRepository,
  FakeCustomerRepository? customerRepository,
  FakePreferencesRepository? preferencesRepository,
  FakeLinkOpener? linkOpener,
  StationNetworkVerifier? stationNetworkVerifier,
  FakeCredentialVault? credentialVault,
  FakeOperatorRepository? operatorRepository,
  FakeBiometricAuthenticator? biometricAuthenticator,
  FakeCatalogRepository? catalogRepository,
  FakeProductImagePicker? productImagePicker,
  FakeWalletRepository? walletRepository,
  FakeSalesImportRepository? salesImportRepository,
  FakeSalesSheetPicker? salesSheetPicker,
  FakeSalesSheetReader? salesSheetReader,
  FakeImportReminder? importReminder,
  FakeRedemptionPermissions? redemptionPermissions,
  FakeRedemptionRepository? redemptionRepository,
  FakePresenceBeacon? presenceBeacon,
  FakePresenceScanner? presenceScanner,
  FakeOperatorAccess? operatorAccess,
  FakeProfileRepository? profileRepository,
  FakeHotPetroModeRepository? hotPetroModeRepository,
  FakeReportsRepository? reportsRepository,
  FakeReportSharer? reportSharer,
}) {
  final auth = authRepository ?? FakeAuthRepository();

  return AppDependencies(
    authRepository: auth,
    customerRepository: customerRepository ?? FakeCustomerRepository(),
    postalCodeLookup: FakePostalCodeLookup(),
    cnpjLookup: FakeCnpjLookup(),
    operatorRepository: operatorRepository ?? FakeOperatorRepository(),
    localCache: FakeLocalCache(auth.events),
    credentialVault:
        credentialVault ?? FakeCredentialVault(events: auth.events),
    preferencesRepository: preferencesRepository ?? FakePreferencesRepository(),
    linkOpener: linkOpener ?? FakeLinkOpener(),
    stationNetworkVerifier:
        stationNetworkVerifier ?? FakeStationNetworkVerifier(null),
    biometricAuthenticator:
        biometricAuthenticator ?? FakeBiometricAuthenticator(kind: null),
    catalogRepository: catalogRepository ?? FakeCatalogRepository(),
    productImagePicker: productImagePicker ?? FakeProductImagePicker(),
    walletRepository: walletRepository ?? FakeWalletRepository(),
    salesImportRepository: salesImportRepository ?? FakeSalesImportRepository(),
    salesSheetPicker: salesSheetPicker ?? FakeSalesSheetPicker(),
    salesSheetReader: salesSheetReader ?? FakeSalesSheetReader(),
    importReminder: importReminder ?? FakeImportReminder(),
    redemptionPermissions: redemptionPermissions ?? FakeRedemptionPermissions(),
    redemptionRepository: redemptionRepository ?? FakeRedemptionRepository(),
    presenceBeacon: presenceBeacon ?? FakePresenceBeacon(),
    presenceScanner: presenceScanner ?? FakePresenceScanner(),
    operatorAccess: operatorAccess ?? FakeOperatorAccess(),
    profileRepository: profileRepository ?? FakeProfileRepository(),
    hotPetroModeRepository:
        hotPetroModeRepository ?? FakeHotPetroModeRepository(),
    reportsRepository: reportsRepository ?? FakeReportsRepository(),
    reportSharer: reportSharer ?? FakeReportSharer(),
    activityReportRenderer: const DocumentActivityReportRenderer(),
  );
}

Widget withDependencies(AppDependencies dependencies, Widget child) {
  return RepositoryProvider.value(value: dependencies, child: child);
}
