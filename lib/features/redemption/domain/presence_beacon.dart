abstract interface class PresenceBeacon {
  Future<void> start(String token);

  Future<void> stop();
}
