import 'package:flutter/foundation.dart';

@immutable
class PresenceSighting {
  const PresenceSighting({required this.token, required this.rssi});

  final String token;
  final int rssi;
}
