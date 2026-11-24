import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String normalized(String path) {
  return File(path).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
}

void main() {
  group('iOS (RNF22)', () {
    final plist = normalized('ios/Runner/Info.plist');

    test('keeps App Transport Security without exceptions, because it does '
        'not apply to the IP address of the station server', () {
      expect(plist, isNot(contains('NSAppTransportSecurity')));
    });

    test('explains the use of the local network', () {
      expect(
        plist,
        contains(
          '<key>NSLocalNetworkUsageDescription</key> '
          '<string>O Conecta usa a rede local para reconhecer o Wi-Fi do '
          'posto e liberar o acesso da equipe.</string>',
        ),
      );
    });
  });

  group('Android (RNF22)', () {
    final gradle = normalized('android/app/build.gradle.kts');

    test('uses the network security config', () {
      expect(
        normalized('android/app/src/main/AndroidManifest.xml'),
        contains(
          'android:networkSecurityConfig="@xml/network_security_config"',
        ),
      );
    });

    test('keeps no fixed address of the station server in the resources', () {
      expect(
        File('android/app/src/main/res/xml/network_security_config.xml')
            .existsSync(),
        isFalse,
      );
    });

    test('allows plain HTTP only to the station server of the build '
        'configuration', () {
      expect(gradle, contains('dartDefines["STATION_SERVER_HOST"]'));
      expect(
        gradle,
        contains(
          '<network-security-config> '
          '<base-config cleartextTrafficPermitted="false" /> '
          '\$stationDomain</network-security-config>',
        ),
      );
      expect(
        gradle,
        contains(
          '<domain-config cleartextTrafficPermitted="true"> '
          '<domain includeSubdomains="false">\$stationServerHost</domain> '
          '</domain-config> ',
        ),
      );
    });
  });

  group('Build configuration (RN19)', () {
    test('lists the keys of the build in the example file', () {
      expect(
        File('conecta.env.example').readAsLinesSync(),
        containsAll([
          'SUPABASE_URL=',
          'SUPABASE_PUBLISHABLE_KEY=',
          'STATION_KEY=',
          'STATION_SERVER_HOST=',
        ]),
      );
    });

    test('keeps the real configuration out of Git', () {
      expect(File('.gitignore').readAsLinesSync(), contains('conecta.env'));
    });
  });
}
