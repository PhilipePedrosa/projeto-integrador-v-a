import 'dart:async';
import 'dart:convert';

import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/features/access/data/http_station_network_verifier.dart';
import 'package:conecta/features/access/presentation/sign_in_state.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../support/app_dependencies.dart';

const key = 'shared-station-key';

void main() {
  Future<void> openSignIn(
    WidgetTester tester,
    Future<http.Response> Function(String nonce) station,
  ) async {
    final verifier = HttpStationNetworkVerifier(
      MockClient((request) => station(request.url.queryParameters['nonce']!)),
      key: key,
      host: '192.0.2.10',
      timeout: const Duration(milliseconds: 50),
    );

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(stationNetworkVerifier: verifier),
        const ConectaApp(initialRoute: Routes.signIn),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }

  Finder control() => find.byType(CupertinoSlidingSegmentedControl<AccessMode>);

  String sign(String nonce, {String withKey = key}) {
    return Hmac(
      sha256,
      utf8.encode(withKey),
    ).convert(utf8.encode(nonce)).toString();
  }

  testWidgets('HU02 criterion 1: on the station network, the "Cliente / '
      'Operador" control appears', (tester) async {
    await openSignIn(tester, (nonce) async => http.Response(sign(nonce), 200));

    expect(control(), findsOneWidget);
  });

  testWidgets('HU02 criterion 2: outside the station network, the control does '
      'not appear and no warning is shown', (tester) async {
    await openSignIn(
      tester,
      (nonce) async => throw http.ClientException('No route to host'),
    );

    expect(control(), findsNothing);
    expect(find.textContaining('posto'), findsNothing);
  });

  testWidgets(
    'HU02 criterion 3: another machine with an invalid signature does '
    'not show the control',
    (tester) async {
      await openSignIn(
        tester,
        (nonce) async => http.Response(sign(nonce, withKey: 'other-key'), 200),
      );

      expect(control(), findsNothing);
    },
  );

  testWidgets('HU02 criterion 4: when the station server does not answer in '
      'time, only the customer access stays', (tester) async {
    await openSignIn(tester, (nonce) => Completer<http.Response>().future);

    expect(control(), findsNothing);
    expect(find.text('Entrar'), findsOneWidget);
  });
}
