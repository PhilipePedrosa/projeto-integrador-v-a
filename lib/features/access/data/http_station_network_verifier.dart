import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:conecta/features/access/domain/network_proof.dart';
import 'package:conecta/features/access/domain/station_network_verifier.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

class HttpStationNetworkVerifier implements StationNetworkVerifier {
  HttpStationNetworkVerifier(
    this._client, {
    required this._key,
    Random? random,
    this._now = DateTime.now,
    this._timeout = defaultTimeout,
  }) : _random = random ?? Random.secure();

  static const defaultTimeout = Duration(seconds: 2);
  static const _randomBytes = 32;
  static final _challenge = Uri.http('10.1.1.22', '/challenge');

  final http.Client _client;
  final String _key;
  final Random _random;
  final DateTime Function() _now;
  final Duration _timeout;

  @override
  Future<NetworkProof?> getProof() async {
    if (_key.isEmpty) {
      return null;
    }

    final nonce = _nonce();

    try {
      final response = await _client
          .get(_challenge.replace(queryParameters: {'nonce': nonce}))
          .timeout(_timeout);
      final signature = response.body.trim();

      return response.statusCode == 200 && _matches(signature, _sign(nonce))
          ? NetworkProof(nonce: nonce, signature: signature)
          : null;
    } on TimeoutException {
      return null;
    } on http.ClientException {
      return null;
    }
  }

  String _nonce() {
    final bytes = List.generate(_randomBytes, (_) => _random.nextInt(256));
    final random = base64Url.encode(bytes).replaceAll('=', '');

    return '${_now().millisecondsSinceEpoch}.$random';
  }

  String _sign(String nonce) {
    return Hmac(
      sha256,
      utf8.encode(_key),
    ).convert(utf8.encode(nonce)).toString();
  }

  static bool _matches(String received, String expected) {
    var difference = received.length ^ expected.length;

    for (
      var index = 0;
      index < min(received.length, expected.length);
      index++
    ) {
      difference |= received.codeUnitAt(index) ^ expected.codeUnitAt(index);
    }

    return difference == 0;
  }
}
