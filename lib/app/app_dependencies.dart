import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/link_opener.dart';
import 'package:conecta/features/access/domain/local_cache.dart';
import 'package:conecta/features/access/domain/preferences_repository.dart';
import 'package:conecta/features/access/domain/station_network_verifier.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';
import 'package:conecta/features/customer_account/domain/postal_code_lookup.dart';

class AppDependencies {
  const AppDependencies({
    required this.authRepository,
    required this.customerRepository,
    required this.postalCodeLookup,
    required this.localCache,
    required this.credentialVault,
    required this.preferencesRepository,
    required this.linkOpener,
    required this.stationNetworkVerifier,
  });

  final AuthRepository authRepository;
  final CustomerRepository customerRepository;
  final PostalCodeLookup postalCodeLookup;
  final LocalCache localCache;
  final CredentialVault credentialVault;
  final PreferencesRepository preferencesRepository;
  final LinkOpener linkOpener;
  final StationNetworkVerifier stationNetworkVerifier;
}
