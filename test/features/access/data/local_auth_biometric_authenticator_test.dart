import 'package:conecta/features/access/data/local_auth_biometric_authenticator.dart';
import 'package:conecta/features/access/domain/biometric_kind.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';

class MockLocalAuthentication extends Mock implements LocalAuthentication {}

void main() {
  late MockLocalAuthentication localAuth;

  setUp(() {
    localAuth = MockLocalAuthentication();
    when(() => localAuth.canCheckBiometrics).thenAnswer((_) async => true);
  });

  LocalAuthBiometricAuthenticator authenticator({
    TargetPlatform platform = TargetPlatform.iOS,
    List<BiometricType> enrolled = const [BiometricType.face],
  }) {
    when(() => localAuth.getAvailableBiometrics())
        .thenAnswer((_) async => enrolled);

    return LocalAuthBiometricAuthenticator(localAuth, platform: platform);
  }

  group('available kind', () {
    test('names the Face ID and the Touch ID of the iPhone', () async {
      expect(await authenticator().availableKind(), BiometricKind.faceId);
      expect(
        await authenticator(enrolled: [BiometricType.fingerprint])
            .availableKind(),
        BiometricKind.touchId,
      );
    });

    test('names the biometrics of Android', () async {
      expect(
        await authenticator(
          platform: TargetPlatform.android,
          enrolled: [BiometricType.strong],
        ).availableKind(),
        BiometricKind.deviceBiometrics,
      );
    });

    test(
      'has no kind without enrolled biometrics or without support',
      () async {
        expect(await authenticator(enrolled: []).availableKind(), isNull);

        when(() => localAuth.canCheckBiometrics).thenAnswer((_) async => false);

        expect(await authenticator().availableKind(), isNull);
      },
    );
  });

  group('authentication', () {
    void respondWith(Future<bool> Function() answer) {
      when(
        () => localAuth.authenticate(
          localizedReason: any(named: 'localizedReason'),
          biometricOnly: any(named: 'biometricOnly'),
        ),
      ).thenAnswer((_) => answer());
    }

    test(
      'asks only for the biometrics, with the reason in Portuguese',
      () async {
        respondWith(() async => true);

        expect(await authenticator().authenticate(), isTrue);
        verify(
          () => localAuth.authenticate(
            localizedReason:
                'Confirme a sua identidade para entrar no Conecta.',
            biometricOnly: true,
          ),
        ).called(1);
      },
    );

    test('confirms the owner with the biometrics or, without it, with the '
        'code of the device (HU37 criterion 7, RN40)', () async {
      respondWith(() async => true);

      expect(await authenticator().confirmOwner(), isTrue);
      verify(
        () => localAuth.authenticate(
          localizedReason: 'Confirme o resgate no Conecta.',
          biometricOnly: false,
        ),
      ).called(1);
    });

    test(
      'treats a cancelled confirmation of the owner as not confirmed',
      () async {
        respondWith(
          () async => throw const LocalAuthException(
            code: LocalAuthExceptionCode.userCanceled,
          ),
        );

        expect(await authenticator().confirmOwner(), isFalse);
      },
    );

    test('treats a cancellation or an error as not recognized', () async {
      respondWith(() async => false);

      expect(await authenticator().authenticate(), isFalse);

      respondWith(
        () async => throw const LocalAuthException(
          code: LocalAuthExceptionCode.userCanceled,
        ),
      );

      expect(await authenticator().authenticate(), isFalse);
    });
  });
}
