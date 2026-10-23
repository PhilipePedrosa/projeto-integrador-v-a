final class InvalidCredentials implements Exception {
  const InvalidCredentials();
}

final class SignInLocked implements Exception {
  const SignInLocked(this.until);

  final DateTime until;
}

final class OutsideStationNetwork implements Exception {
  const OutsideStationNetwork();
}
