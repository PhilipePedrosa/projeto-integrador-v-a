import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/biometric_authenticator.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:conecta/features/access/domain/biometric_preference.dart';
import 'package:conecta/features/access/domain/credential_vault.dart';
import 'package:conecta/features/access/domain/link_opener.dart';
import 'package:conecta/features/access/domain/local_cache.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/preferences_repository.dart';
import 'package:conecta/features/access/domain/sign_in_outcome.dart';
import 'package:conecta/features/access/domain/station_network_verifier.dart';
import 'package:conecta/features/access/domain/stored_login.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.failure,
    this.role = Role.customer,
    this.issuedCredential,
    this.current,
    this.temporaryPassword = false,
    this.changeFailure,
  });

  final Exception? failure;
  final Role role;
  final String? issuedCredential;
  final Session? current;
  final bool temporaryPassword;
  final Exception? changeFailure;
  final changedPasswords = <String>[];
  final attempts = <(String, String)>[];
  final proofs = <NetworkProof?>[];
  final credentials = <String?>[];
  final events = <String>[];

  @override
  Future<SignInOutcome> signIn(
    String identifier,
    String password, {
    NetworkProof? proof,
    String? deviceCredential,
  }) async {
    attempts.add((identifier, password));
    proofs.add(proof);
    credentials.add(deviceCredential);

    if (failure case final failure?) {
      throw failure;
    }

    return SignInOutcome(
      session: Session(
        userId: role == Role.customer ? 'customer-1' : 'operator-1',
        role: role,
        temporaryPassword: temporaryPassword,
      ),
      deviceCredential: issuedCredential,
    );
  }

  @override
  Future<Session> changePassword(Password newPassword) async {
    if (changeFailure case final failure?) {
      throw failure;
    }

    changedPasswords.add(newPassword.value);

    return Session(userId: 'operator-1', role: role);
  }

  @override
  Future<Session?> currentSession() async => current;

  @override
  Future<void> signOut() async => events.add('sign out');

  @override
  Future<Session> enterHotPetroMode(NetworkProof proof) async {
    proofs.add(proof);

    if (failure case final failure?) {
      throw failure;
    }

    return const Session(userId: 'station', role: Role.station);
  }
}

class FakeCredentialVault implements CredentialVault {
  FakeCredentialVault({this.stored, this.login, List<String>? events})
    : events = events ?? [];

  String? stored;
  StoredLogin? login;
  final List<String> events;

  @override
  Future<void> saveLogin(StoredLogin login) async => this.login = login;

  @override
  Future<StoredLogin?> readLogin() async => login;

  @override
  Future<void> deleteLogin() async {
    login = null;
    events.add('delete login');
  }

  @override
  Future<String?> readDeviceCredential() async => stored;

  @override
  Future<void> saveDeviceCredential(String credential) async {
    stored = credential;
  }

  @override
  Future<void> deleteDeviceCredential() async {
    stored = null;
    events.add('delete credential');
  }
}

class FakeLocalCache implements LocalCache {
  FakeLocalCache(this.events);

  final List<String> events;

  @override
  Future<void> clear() async => events.add('clear cache');
}

class FakePreferencesRepository implements PreferencesRepository {
  FakePreferencesRepository({
    this.biometrics = BiometricPreference.notOffered,
    this.tutorialSeen = false,
  });

  AppTheme stored = AppTheme.automatic;
  BiometricPreference biometrics;
  bool tutorialSeen;

  @override
  Future<bool> redemptionTutorialSeen() async => tutorialSeen;

  @override
  Future<void> markRedemptionTutorialSeen() async => tutorialSeen = true;

  @override
  Future<BiometricPreference> biometricPreference() async => biometrics;

  @override
  Future<void> setBiometricPreference(BiometricPreference preference) async {
    biometrics = preference;
  }

  @override
  Future<AppTheme> theme() async => stored;

  @override
  Future<void> setTheme(AppTheme theme) async => stored = theme;
}

class FakeLinkOpener implements LinkOpener {
  final opened = <Uri>[];

  @override
  Future<void> open(Uri uri) async => opened.add(uri);
}

class FakeStationNetworkVerifier implements StationNetworkVerifier {
  FakeStationNetworkVerifier(this.proof);

  final NetworkProof? proof;

  @override
  Future<NetworkProof?> getProof() async => proof;
}

class FakeBiometricAuthenticator implements BiometricAuthenticator {
  FakeBiometricAuthenticator({
    this.kind = BiometricKind.faceId,
    this.recognizes = true,
  });

  final BiometricKind? kind;
  final bool recognizes;
  var prompts = 0;
  var ownerConfirmations = 0;

  @override
  Future<BiometricKind?> availableKind() async => kind;

  @override
  Future<bool> authenticate() async {
    prompts++;

    return recognizes;
  }

  @override
  Future<bool> confirmOwner() async {
    ownerConfirmations++;

    return recognizes;
  }
}
