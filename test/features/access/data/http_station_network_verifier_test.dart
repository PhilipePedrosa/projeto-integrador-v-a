import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:conecta/features/access/data/http_station_network_verifier.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const key = 'shared-station-key';
const host = '192.0.2.10';

String sign(String nonce) {
  return Hmac(sha256, utf8.encode(key)).convert(utf8.encode(nonce)).toString();
}

void main() {
  final now = DateTime.utc(2026, 10, 22, 22);
  final requests = <Uri>[];

  HttpStationNetworkVerifier verifier(
    Future<http.Response> Function(Uri uri) respond, {
    String stationKey = key,
    String stationHost = host,
    Duration timeout = HttpStationNetworkVerifier.defaultTimeout,
  }) {
    requests.clear();

    return HttpStationNetworkVerifier(
      MockClient((request) {
        requests.add(request.url);

        return respond(request.url);
      }),
      key: stationKey,
      host: stationHost,
      random: Random(7),
      now: () => now,
      timeout: timeout,
    );
  }

  test('sends a nonce made of the timestamp and 32 random bytes to the '
      'configured station server (RN19)', () async {
    await verifier((uri) async => http.Response('', 404)).getProof();

    final uri = requests.single;
    final [timestamp, random] = uri.queryParameters['nonce']!.split('.');

    expect(uri.replace(query: ''), Uri.parse('http://$host/challenge?'));
    expect(timestamp, '${now.millisecondsSinceEpoch}');
    expect(base64Url.decode('$random='), hasLength(32));
  });

  test('gives no proof and asks nothing without the station server address '
      '(RN19)', () async {
    final proof = await verifier(
      (uri) async => http.Response(sign(uri.queryParameters['nonce']!), 200),
      stationHost: '',
    ).getProof();

    expect(proof, isNull);
    expect(requests, isEmpty);
  });

  test('gives the proof when the signature is valid (criterion 1)', () async {
    final proof = await verifier(
      (uri) async =>
          http.Response('${sign(uri.queryParameters['nonce']!)}\n', 200),
    ).getProof();

    final nonce = requests.single.queryParameters['nonce']!;

    expect(proof?.nonce, nonce);
    expect(proof?.signature, sign(nonce));
  });

  test(
    'gives no proof when another machine signs it wrong (criterion 3)',
    () async {
      final proof = await verifier(
        (uri) async => http.Response(sign('another nonce'), 200),
      ).getProof();

      expect(proof, isNull);
    },
  );

  test('gives no proof when the station server does not answer in time '
      '(criterion 4)', () async {
    final proof = await verifier(
      (uri) => Completer<http.Response>().future,
      timeout: const Duration(milliseconds: 10),
    ).getProof();

    expect(proof, isNull);
  });

  test('waits 2 seconds for the station server', () {
    expect(
      HttpStationNetworkVerifier.defaultTimeout,
      const Duration(seconds: 2),
    );
  });

  test('gives no proof when the network fails or the server refuses', () async {
    final unreachable = await verifier(
      (uri) async => throw http.ClientException('No route to host'),
    ).getProof();
    final refused = await verifier((uri) async => http.Response('', 400))
        .getProof();

    expect(unreachable, isNull);
    expect(refused, isNull);
  });

  test('does not ask the network without the station key', () async {
    final proof = await verifier(
      (uri) async => http.Response('', 200),
      stationKey: '',
    ).getProof();

    expect(proof, isNull);
    expect(requests, isEmpty);
  });
}
