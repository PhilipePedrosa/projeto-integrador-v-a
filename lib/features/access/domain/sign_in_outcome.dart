import 'package:conecta/core/domain/session.dart';

class SignInOutcome {
  const SignInOutcome({required this.session, this.deviceCredential});

  final Session session;
  final String? deviceCredential;
}
