import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/synchronizer.dart';
import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/person_type.dart';
import 'package:conecta/features/customer_account/data/cached_profile_repository.dart';
import 'package:conecta/features/customer_account/data/profile_local_data_source.dart';
import 'package:conecta/features/customer_account/data/profile_remote_data_source.dart';
import 'package:conecta/features/customer_account/domain/profile_changes.dart';
import 'package:conecta/features/customer_account/domain/profile_repository.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../support/sync_fakes.dart';

class FakeProfileRemote extends FakeTablesRemote implements ProfileRemote {
  final updates = <Map<String, Object?>>[];
  Exception? refusal;

  @override
  Future<void> updateProfile(Map<String, Object?> changes) async {
    if (offline) {
      throw Exception('offline');
    }

    if (refusal case final refusal?) {
      throw refusal;
    }

    updates.add(changes);
    final profile = tables['profiles']!.single;

    tables['profiles'] = [
      {
        ...profile,
        'phone': changes['p_phone'],
        'email': changes['p_email'],
        'updated_at': '2026-11-30T19:10:00+00:00',
      },
    ];
  }
}

void main() {
  late LocalDatabase database;
  late FakeProfileRemote remote;
  late CachedProfileRepository repository;

  const changes = ProfileChanges(
    name: 'Maria',
    lastName: 'Souza',
    phone: '62988887777',
    email: 'maria@example.com',
    address: Address(
      postalCode: '74000000',
      street: 'Avenida Goiás',
      district: 'Setor Central',
      city: 'Goiânia',
      state: 'GO',
    ),
  );

  setUp(() {
    database = LocalDatabase(NativeDatabase.memory());
    remote = FakeProfileRemote()
      ..tables.addAll({
        'users': [
          {
            'id': 'maria',
            'identifier': '52998224725',
            'created_at': '2026-09-02T13:00:00+00:00',
            'updated_at': '2026-09-02T13:00:00+00:00',
          },
        ],
        'profiles': [
          {
            'id': 'maria',
            'person_type': 'PF',
            'name': 'Maria',
            'last_name': 'Souza',
            'legal_name': null,
            'trade_name': null,
            'registration_status': null,
            'phone': '62999998888',
            'email': 'maria@example.com',
            'postal_code': '74000000',
            'street': 'Avenida Goiás',
            'district': 'Setor Central',
            'city': 'Goiânia',
            'state': 'GO',
            'updated_at': '2026-11-01T12:00:00+00:00',
          },
        ],
      });
    repository = CachedProfileRepository(
      remote,
      ProfileLocalDataSource(database, now: () => DateTime.utc(2026, 11, 30)),
      Synchronizer(database),
    );
  });

  tearDown(() => database.close());

  test('keeps the account of the server on the device', () async {
    await repository.synchronize();

    final account = await repository.watch().first;

    expect(account!.document.formatted(), '529.982.247-25');
    expect(account.customerSince, DateTime.utc(2026, 9, 2, 13));
    expect(account.profile.personType, PersonType.individual);
    expect(account.profile.phone, '62999998888');
    expect(account.profile.address!.street, 'Avenida Goiás');
  });

  test('sends the changes and keeps the profile of the server (HU10 '
      'criterion 1)', () async {
    await repository.synchronize();

    final outcome = await repository.save(changes);

    expect(outcome, SaveOutcome.sent);
    expect(remote.updates.single, {
      'p_name': 'Maria',
      'p_last_name': 'Souza',
      'p_phone': '62988887777',
      'p_email': 'maria@example.com',
      'p_postal_code': '74000000',
      'p_street': 'Avenida Goiás',
      'p_district': 'Setor Central',
      'p_city': 'Goiânia',
      'p_state': 'GO',
    });
    expect((await repository.watch().first)!.profile.phone, '62988887777');
    expect(await repository.pendingChanges(), 0);
  });

  test('keeps the change in the queue and on the device without the '
      'connection (HU10 criterion 3)', () async {
    await repository.synchronize();
    remote.offline = true;

    final outcome = await repository.save(changes);

    expect(outcome, SaveOutcome.queued);
    expect(remote.updates, isEmpty);
    expect(await repository.pendingChanges(), 1);
    expect((await repository.watch().first)!.profile.phone, '62988887777');
  });

  test('sends the queued change when the connection comes back (HU10 '
      'criterion 3)', () async {
    await repository.synchronize();
    remote.offline = true;
    await repository.save(changes);
    await expectLater(repository.synchronize(), throwsException);

    remote.offline = false;
    await repository.synchronize();

    expect(remote.updates, hasLength(1));
    expect(await repository.pendingChanges(), 0);
    expect((await repository.watch().first)!.profile.phone, '62988887777');
  });

  test('counts the failed attempts of a queued change', () async {
    await repository.synchronize();
    remote.offline = true;
    await repository.save(changes);

    await expectLater(repository.synchronize(), throwsException);
    await expectLater(repository.synchronize(), throwsException);

    final queued = await database
        .select(database.pendingOperations)
        .getSingle();

    expect(queued.attempts, 2);
  });

  test('drops a queued change that the server refuses', () async {
    await repository.synchronize();
    remote.offline = true;
    await repository.save(changes);

    remote
      ..offline = false
      ..refusal = const PostgrestException(message: 'refused', code: '42501');
    await repository.synchronize();

    expect(await repository.pendingChanges(), 0);
    expect((await repository.watch().first)!.profile.phone, '62999998888');
  });

  test('passes on the e-mail of another account', () async {
    await repository.synchronize();
    remote.refusal = const EmailAlreadyInUse();

    await expectLater(
      repository.save(changes),
      throwsA(isA<EmailAlreadyInUse>()),
    );
    expect(await repository.pendingChanges(), 0);
  });
}
