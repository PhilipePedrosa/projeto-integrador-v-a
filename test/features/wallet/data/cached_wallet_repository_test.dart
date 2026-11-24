import 'package:conecta/core/data/local/local_database.dart';
import 'package:conecta/core/data/synchronizer.dart';
import 'package:conecta/core/domain/transaction_type.dart';
import 'package:conecta/features/wallet/data/cached_wallet_repository.dart';
import 'package:conecta/features/wallet/data/wallet_local_data_source.dart';
import 'package:decimal/decimal.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/sync_fakes.dart';

void main() {
  final checkTime = DateTime.utc(2026, 11, 10, 22, 5);
  late LocalDatabase database;
  late FakeTablesRemote remote;
  late CachedWalletRepository repository;

  Map<String, Object?> transaction(
    String id,
    String occurredAt, {
    int type = 1,
    Object? points = 38.2,
    Object? liters = 38.2,
    String updatedAt = '2026-11-09T12:00:00+00:00',
  }) {
    return {
      'id': id,
      'wallet_id': 'maria',
      'type': type,
      'points': points,
      'liters': liters,
      'description': 'Gasolina comum, 38,20 L',
      'occurred_at': occurredAt,
      'updated_at': updatedAt,
    };
  }

  Map<String, Object?> fuelRow(String id, String name) {
    return {
      'id': id,
      'name': name,
      'price_per_liter': 6.29,
      'points_per_liter': 1,
      'deleted_at': null,
      'updated_at': '2026-11-09T12:00:00+00:00',
    };
  }

  setUp(() {
    database = LocalDatabase(NativeDatabase.memory());
    remote = FakeTablesRemote()
      ..tables.addAll({
        'fuels': [
          fuelRow('gasolina', 'Gasolina comum'),
          fuelRow('etanol', 'Etanol'),
        ],
        'discount_types': [
          {
            'id': 't200',
            'fuel_id': 'gasolina',
            'amount': 20,
            'milestone_liters': 200,
            'validity_days': 30,
            'non_cumulative': false,
            'deleted_at': '2026-11-05T12:00:00+00:00',
            'updated_at': '2026-11-09T12:00:00+00:00',
          },
        ],
        'wallets': [
          {
            'id': 'maria',
            'points': 248.5,
            'updated_at': '2026-11-09T12:00:00+00:00',
          },
        ],
        'wallet_fuel_volumes': [
          {
            'id': 'gasolina',
            'liters': 252.8,
            'updated_at': '2026-11-09T12:00:00+00:00',
          },
          {
            'id': 'etanol',
            'liters': 38.2,
            'updated_at': '2026-11-09T12:00:00+00:00',
          },
        ],
        'discounts': [
          {
            'id': 'd1',
            'discount_type_id': 't200',
            'fuel_id': 'gasolina',
            'amount': 20,
            'earned_at': '2026-11-01T12:00:00+00:00',
            'valid_until': '2026-12-01T12:00:00+00:00',
            'used_at': null,
            'updated_at': '2026-11-09T12:00:00+00:00',
          },
        ],
        'refuelings': [
          for (var day = 1; day <= 55; day++)
            {
              'id': 'sale-$day',
              'sold_at': DateTime.utc(
                2026,
                9,
                1,
              ).add(Duration(days: day)).toIso8601String(),
              'fuel_id': 'gasolina',
              'liters': 38.2,
              'amount': 240.28,
              'unit_price': 6.29,
              'points': 38.2,
              'credited_at': '2026-11-02T12:00:00+00:00',
              'updated_at': '2026-11-09T12:00:00+00:00',
            },
        ],
        'wallet_transactions': [
          transaction('t1', '2026-10-06T15:20:00+00:00'),
          transaction(
            't2',
            '2026-10-12T12:00:00+00:00',
            type: 2,
            points: null,
            liters: null,
          ),
          transaction('t3', '2026-10-08T10:58:00+00:00', type: 4, points: -80),
        ],
      });
    repository = CachedWalletRepository(
      remote,
      WalletLocalDataSource(database),
      Synchronizer(database, now: () => checkTime),
    );
  });

  tearDown(() => database.close());

  test('shows the wallet kept on the device after the synchronization '
      '(criterion 1)', () async {
    await repository.synchronize();

    final wallet = (await repository.watch().first)!;

    expect(wallet.points, Decimal.parse('248.5'));
    expect(wallet.totalLiters(), Decimal.parse('291'));
    expect(wallet.discounts.single.id, 'd1');
    expect(wallet.discounts.single.amount, Decimal.fromInt(20));
    expect(wallet.discounts.single.validUntil, DateTime.utc(2026, 12, 1, 12));
  });

  test('joins the liters and the discounts with their fuel and type, even '
      'a deleted type (HU15, RN33)', () async {
    await repository.synchronize();

    final wallet = (await repository.watch().first)!;
    final gasoline = wallet.fuelVolumes
        .firstWhere((volume) => volume.fuel.id == 'gasolina')
        .fuel;

    expect(gasoline.name, 'Gasolina comum');
    expect(wallet.litersOf(gasoline), Decimal.parse('252.8'));
    expect(wallet.discounts.single.type.fuel.name, 'Gasolina comum');
    expect(wallet.discounts.single.type.milestoneLiters, Decimal.fromInt(200));
  });

  test('keeps the moment a discount was used (RN31)', () async {
    remote.tables['discounts'] = [
      {
        ...remote.tables['discounts']!.single,
        'used_at': '2026-11-05T15:00:00+00:00',
      },
    ];

    await repository.synchronize();

    final wallet = (await repository.watch().first)!;

    expect(wallet.discounts.single.usedAt, DateTime.utc(2026, 11, 5, 15));
    expect(wallet.availableDiscounts(checkTime), isEmpty);
  });

  test('lists the refuelings from the newest, in pages of 50, with the fuel '
      '(HU14 criteria 1 and 2)', () async {
    await repository.synchronize();

    final first = await repository.refuelings(page: 0);
    final second = await repository.refuelings(page: 1);
    final newest = first.first;

    expect(first, hasLength(50));
    expect(second, hasLength(5));
    expect(newest.saleNumber, 'sale-55');
    expect(newest.soldAt, DateTime.utc(2026, 10, 26));
    expect(newest.fuel.name, 'Gasolina comum');
    expect(newest.liters, Decimal.parse('38.2'));
    expect(newest.amount, Decimal.parse('240.28'));
    expect(newest.unitPrice, Decimal.parse('6.29'));
    expect(newest.points, Decimal.parse('38.2'));
    expect(newest.creditedAt, DateTime.utc(2026, 11, 2, 12));
    expect(second.last.saleNumber, 'sale-1');
  });

  test('has no wallet before the first synchronization', () async {
    expect(await repository.watch().first, isNull);
  });

  test('lists the history from the newest transaction (criterion 2)', () async {
    await repository.synchronize();

    final history = await repository.transactions(page: 0);

    expect(history.map((item) => item.type), [
      TransactionType.discountEarned,
      TransactionType.redemption,
      TransactionType.refueling,
    ]);
    expect(history[1].points, Decimal.fromInt(-80));
    expect(history[0].points, isNull);
    expect(history[2].liters, Decimal.parse('38.2'));
    expect(history[2].description, 'Gasolina comum, 38,20 L');
    expect(history[2].occurredAt, DateTime.utc(2026, 10, 6, 15, 20));
  });

  test('reads the history in pages of 50 transactions (RNF20)', () async {
    remote.tables['wallet_transactions'] = [
      for (var day = 1; day <= 55; day++)
        transaction(
          't$day',
          DateTime.utc(2026, 9, 1).add(Duration(days: day)).toIso8601String(),
        ),
    ];

    await repository.synchronize();

    final first = await repository.transactions(page: 0);
    final second = await repository.transactions(page: 1);

    expect(first, hasLength(50));
    expect(second, hasLength(5));
    expect(second.last.occurredAt, DateTime.utc(2026, 9, 2));
  });

  test('keeps the moment of the last synchronization (criterion 3)', () async {
    expect(await repository.lastSynchronizedAt(), isNull);

    await repository.synchronize();

    expect((await repository.lastSynchronizedAt())?.toUtc(), checkTime);
  });

  test(
    'keeps the stored data when the device is offline (criterion 3)',
    () async {
      await repository.synchronize();
      remote.offline = true;

      await expectLater(repository.synchronize(), throwsA(isA<Exception>()));
      expect((await repository.watch().first)?.points, Decimal.parse('248.5'));
      expect((await repository.lastSynchronizedAt())?.toUtc(), checkTime);
    },
  );

  test('asks only for the records changed since the last synchronization '
      '(criterion 4)', () async {
    await repository.synchronize();
    remote.requests.clear();
    remote.tables['wallet_transactions']!.add(
      transaction(
        't4',
        '2026-11-10T12:00:00+00:00',
        updatedAt: '2026-11-10T12:00:00+00:00',
      ),
    );

    await repository.synchronize();

    expect(remote.requests, [
      ('fuels', DateTime.utc(2026, 11, 9, 12)),
      ('discount_types', DateTime.utc(2026, 11, 9, 12)),
      ('wallets', DateTime.utc(2026, 11, 9, 12)),
      ('wallet_fuel_volumes', DateTime.utc(2026, 11, 9, 12)),
      ('discounts', DateTime.utc(2026, 11, 9, 12)),
      ('wallet_transactions', DateTime.utc(2026, 11, 9, 12)),
      ('refuelings', DateTime.utc(2026, 11, 9, 12)),
    ]);
    expect(await repository.transactions(page: 0), hasLength(4));
  });
}
