import 'package:conecta/core/domain/password.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/sign_in_outcome.dart';

abstract interface class AuthRepository {
  Future<SignInOutcome> signIn(
    String identifier,
    String password, {
    NetworkProof? proof,
    String? deviceCredential,
  });

  Future<Session?> currentSession();

  Future<Session> changePassword(Password newPassword);

  Future<void> signOut();

  Future<Session> enterHotPetroMode(NetworkProof proof);
}
