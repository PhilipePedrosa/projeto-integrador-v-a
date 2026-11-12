final class UnreadableSheet implements Exception {
  const UnreadableSheet(this.message);

  final String message;
}

final class UnknownFuels implements Exception {
  const UnknownFuels(this.names);

  final List<String> names;
}
