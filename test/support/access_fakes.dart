import 'package:conecta/core/domain/document.dart';
import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/app_theme.dart';
import 'package:conecta/features/access/domain/auth_repository.dart';
import 'package:conecta/features/access/domain/link_opener.dart';
import 'package:conecta/features/access/domain/local_cache.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/preferences_repository.dart';
import 'package:conecta/features/access/domain/station_network_verifier.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.failure});

  final Exception? failure;
  final attempts = <(String, String)>[];
  final events = <String>[];

  @override
  Future<Session> signIn(Document identifier, Password password) async {
    attempts.add((identifier.value, password.value));

    if (failure case final failure?) {
      throw failure;
    }

    return const Session(userId: 'customer-1', role: Role.customer);
  }

  @override
  Future<void> signOut() async => events.add('sign out');
}

class FakeLocalCache implements LocalCache {
  FakeLocalCache(this.events);

  final List<String> events;

  @override
  Future<void> clear() async => events.add('clear cache');
}

class FakePreferencesRepository implements PreferencesRepository {
  AppTheme stored = AppTheme.automatic;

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
