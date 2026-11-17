abstract final class PresenceUuid {
  static const _prefix = 'c0ec7a00';

  static String encode(String token) {
    final hex = '$_prefix$token';

    return [
      hex.substring(0, 8),
      hex.substring(8, 12),
      hex.substring(12, 16),
      hex.substring(16, 20),
      hex.substring(20),
    ].join('-');
  }

  static String? decode(String uuid) {
    final hex = uuid.toLowerCase().replaceAll('-', '');

    return hex.length == 32 && hex.startsWith(_prefix)
        ? hex.substring(_prefix.length)
        : null;
  }
}
