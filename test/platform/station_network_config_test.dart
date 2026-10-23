import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String normalized(String path) {
  return File(path).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
}

void main() {
  group('iOS (RNF22)', () {
    final plist = normalized('ios/Runner/Info.plist');

    test('allows plain HTTP only to the station server', () {
      expect(
        plist,
        contains(
          '<key>NSAppTransportSecurity</key> <dict> '
          '<key>NSExceptionDomains</key> <dict> '
          '<key>10.1.1.22</key> <dict> '
          '<key>NSExceptionAllowsInsecureHTTPLoads</key> <true/> '
          '</dict> </dict> </dict>',
        ),
      );
      expect(plist, isNot(contains('NSAllowsArbitraryLoads')));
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
    test('uses the network security config', () {
      expect(
        normalized('android/app/src/main/AndroidManifest.xml'),
        contains(
          'android:networkSecurityConfig="@xml/network_security_config"',
        ),
      );
    });

    test('allows plain HTTP only to the station server', () {
      expect(
        normalized('android/app/src/main/res/xml/network_security_config.xml'),
        contains(
          '<network-security-config> '
          '<base-config cleartextTrafficPermitted="false" /> '
          '<domain-config cleartextTrafficPermitted="true"> '
          '<domain includeSubdomains="false">10.1.1.22</domain> '
          '</domain-config> </network-security-config>',
        ),
      );
    });
  });
}
