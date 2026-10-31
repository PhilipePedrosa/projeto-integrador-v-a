import 'dart:convert';
import 'dart:typed_data';

import 'package:conecta/features/catalog/data/catalog_remote_data_source.dart';
import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/discount_type_draft.dart';
import 'package:conecta/features/catalog/domain/fuel_draft.dart';
import 'package:conecta/features/catalog/domain/picked_image.dart';
import 'package:conecta/features/catalog/domain/product_draft.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockStorageClient extends Mock implements SupabaseStorageClient {}

class MockStorageFileApi extends Mock implements StorageFileApi {}

void main() {
  late MockSupabaseClient client;
  late List<Uri> requests;
  late List<http.Request> sent;

  void respondWith(int status, String body) {
    when(() => client.rest).thenReturn(
      PostgrestClient(
        'https://station.test/rest/v1',
        httpClient: MockClient((request) async {
          requests.add(request.url);
          sent.add(request);

          return http.Response(
            body,
            status,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
  }

  setUp(() {
    client = MockSupabaseClient();
    requests = [];
    sent = [];
    respondWith(
      200,
      '[{"id": "a", "updated_at": "2026-10-27T12:00:00+00:00"}]',
    );
  });

  test('asks for the records changed since the last synchronization, in '
      'order and by page (sd16)', () async {
    final rows = await CatalogRemoteDataSource(client).changedSince(
      'fuels',
      DateTime.utc(2026, 10, 27, 9),
      offset: 50,
      limit: 50,
    );

    expect(rows.single['id'], 'a');
    expect(requests.single.path, '/rest/v1/fuels');
    expect(requests.single.queryParameters, {
      'select': '*',
      'updated_at': 'gt.2026-10-27T09:00:00.000Z',
      'order': 'updated_at.asc.nullslast,id.asc.nullslast',
      'offset': '50',
      'limit': '50',
    });
  });

  test('asks for every record in the first synchronization', () async {
    await CatalogRemoteDataSource(client)
        .changedSince('fuels', null, offset: 0, limit: 50);

    expect(requests.single.queryParameters.containsKey('updated_at'), isFalse);
  });

  group('fuel management (sd33)', () {
    final draft = FuelDraft(
      id: 'id-gasoline',
      name: 'Gasolina comum',
      pricePerLiter: Decimal.parse('6.49'),
      pointsPerLiter: Decimal.parse('1.5'),
    );

    test('saves the fuel through save_fuel', () async {
      respondWith(200, '"id-gasoline"');

      await CatalogRemoteDataSource(client).saveFuel(draft);

      expect(sent.single.method, 'POST');
      expect(requests.single.path, '/rest/v1/rpc/save_fuel');
      expect(jsonDecode(sent.single.body), {
        'p_id': 'id-gasoline',
        'p_name': 'Gasolina comum',
        'p_price_per_liter': '6.49',
        'p_points_per_liter': '1.5',
      });
    });

    test('tells that the name belongs to another fuel', () async {
      respondWith(409, '{"code": "23505", "message": "duplicate key"}');

      await expectLater(
        CatalogRemoteDataSource(client).saveFuel(draft),
        throwsA(isA<DuplicatedFuelName>()),
      );
    });

    test('marks the fuel as deleted', () async {
      respondWith(204, '');

      await CatalogRemoteDataSource(client).deleteFuel('id-gasoline');

      expect(sent.single.method, 'PATCH');
      expect(requests.single.queryParameters, {'id': 'eq.id-gasoline'});
      expect((jsonDecode(sent.single.body) as Map<String, Object?>).keys, [
        'deleted_at',
      ]);
    });
  });

  group('product management (sd31)', () {
    late MockStorageFileApi bucket;

    setUpAll(() {
      registerFallbackValue(Uint8List(0));
      registerFallbackValue(const FileOptions());
    });

    setUp(() {
      final storage = MockStorageClient();

      bucket = MockStorageFileApi();
      when(() => client.storage).thenReturn(storage);
      when(() => storage.from('products')).thenReturn(bucket);
    });

    test('uploads the image with a new name to the products space', () async {
      when(
        () => bucket.uploadBinary(
          any(),
          any(),
          fileOptions: any(named: 'fileOptions'),
        ),
      ).thenAnswer((_) async => 'products/x.png');

      final path = await CatalogRemoteDataSource(client).uploadImage(
        PickedImage(bytes: Uint8List.fromList([1, 2]), extension: 'png'),
      );
      final captured = verify(
        () => bucket.uploadBinary(
          captureAny(),
          captureAny(),
          fileOptions: captureAny(named: 'fileOptions'),
        ),
      ).captured;

      expect(path, matches(RegExp(r'^[0-9a-f]{32}\.png$')));
      expect(captured[0], path);
      expect(captured[1], [1, 2]);
      expect((captured[2] as FileOptions).contentType, 'image/png');
    });

    test('gives the public address of the image', () {
      when(() => bucket.getPublicUrl('a.jpg'))
          .thenReturn('https://station.test/products/a.jpg');

      expect(
        CatalogRemoteDataSource(client).imageUrl('a.jpg'),
        'https://station.test/products/a.jpg',
      );
    });

    final draft = ProductDraft(
      name: 'Boné',
      price: Decimal.parse('30'),
      pointsCost: Decimal.parse('250'),
    );

    test('registers a new product with the image', () async {
      respondWith(201, '');

      await CatalogRemoteDataSource(client)
          .saveProduct(draft, imagePath: 'a.jpg');

      expect(sent.single.method, 'POST');
      expect(requests.single.path, '/rest/v1/products');
      expect(jsonDecode(sent.single.body), {
        'name': 'Boné',
        'price': '30',
        'points_cost': '250',
        'image_path': 'a.jpg',
      });
    });

    test('changes a product without sending the image again', () async {
      respondWith(204, '');

      await CatalogRemoteDataSource(client).saveProduct(
        ProductDraft(
          id: 'id-bone',
          name: 'Boné',
          price: Decimal.parse('32'),
          pointsCost: Decimal.parse('250'),
        ),
      );

      expect(sent.single.method, 'PATCH');
      expect(requests.single.queryParameters, {'id': 'eq.id-bone'});
      expect(
        (jsonDecode(sent.single.body) as Map<String, Object?>).keys,
        unorderedEquals(['name', 'price', 'points_cost']),
      );
    });

    test('marks the product as deleted', () async {
      respondWith(204, '');

      await CatalogRemoteDataSource(client).deleteProduct('id-bone');

      expect(sent.single.method, 'PATCH');
      expect(requests.single.path, '/rest/v1/products');
      expect((jsonDecode(sent.single.body) as Map<String, Object?>).keys, [
        'deleted_at',
      ]);
    });
  });

  group('discount management (sd32)', () {
    test('registers a new type of discount', () async {
      respondWith(201, '');

      await CatalogRemoteDataSource(client).saveDiscountType(
        DiscountTypeDraft(
          fuelId: 'id-gasoline',
          amount: Decimal.parse('20'),
          milestoneLiters: Decimal.parse('200'),
          validityDays: 30,
          nonCumulative: false,
        ),
      );

      expect(sent.single.method, 'POST');
      expect(requests.single.path, '/rest/v1/discount_types');
      expect(jsonDecode(sent.single.body), {
        'fuel_id': 'id-gasoline',
        'amount': '20',
        'milestone_liters': '200',
        'validity_days': 30,
        'non_cumulative': false,
      });
    });

    test('changes a type of discount', () async {
      respondWith(204, '');

      await CatalogRemoteDataSource(client).saveDiscountType(
        DiscountTypeDraft(
          id: 'id-type',
          fuelId: 'id-gasoline',
          amount: Decimal.parse('25'),
          milestoneLiters: Decimal.parse('200'),
          validityDays: 15,
          nonCumulative: true,
        ),
      );

      expect(sent.single.method, 'PATCH');
      expect(requests.single.queryParameters, {'id': 'eq.id-type'});
    });

    test('marks the type of discount as deleted', () async {
      respondWith(204, '');

      await CatalogRemoteDataSource(client).deleteDiscountType('id-type');

      expect(sent.single.method, 'PATCH');
      expect(requests.single.path, '/rest/v1/discount_types');
      expect((jsonDecode(sent.single.body) as Map<String, Object?>).keys, [
        'deleted_at',
      ]);
    });
  });
}
