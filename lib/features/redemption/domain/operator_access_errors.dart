final class WrongOperatorPassword implements Exception {
  const WrongOperatorPassword();
}

final class OperatorLocked implements Exception {
  const OperatorLocked(this.until);

  final DateTime until;
}

final class OperatorRefused implements Exception {
  const OperatorRefused();
}
