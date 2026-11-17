import 'package:conecta/features/redemption/domain/presence_uuid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'carries the identifier inside a service UUID of the Conecta (RN42)',
    () {
      expect(
        PresenceUuid.encode('0123456789abcdef01234567'),
        'c0ec7a00-0123-4567-89ab-cdef01234567',
      );
    },
  );

  test('reads the identifier back from the service UUID in any case', () {
    expect(
      PresenceUuid.decode('C0EC7A00-0123-4567-89AB-CDEF01234567'),
      '0123456789abcdef01234567',
    );
  });

  test('ignores the service UUIDs of other apps', () {
    expect(PresenceUuid.decode('0000180f-0000-1000-8000-00805f9b34fb'), isNull);
    expect(PresenceUuid.decode('c0ec7a00-0123'), isNull);
  });
}
