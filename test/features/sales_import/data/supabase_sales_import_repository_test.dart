import 'package:conecta/features/sales_import/data/supabase_sales_import_repository.dart';
import 'package:conecta/features/sales_import/domain/sale_row.dart';
import 'package:conecta/features/sales_import/domain/sales_import_errors.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MockSupabaseClient extends Mock implements SupabaseClient {}

class MockFunctionsClient extends Mock implements FunctionsClient {}

const summary = {
  'id': 'import-1',
  'file_name': 'vendas-outubro.xlsx',
  'period_start': '2026-09-28T11:00:00+00:00',
  'period_end': '2026-10-12T01:00:00+00:00',
  'eligible_count': 312,
  'uncredited_count': 401,
  'ignored_count': 571,
  'imported_at': '2026-10-14T11:40:00+00:00',
};

final sheet = SalesSheet(
  fileName: 'vendas-outubro.xlsx',
  rows: [
    SaleRow(
      saleNumber: '1001',
      soldAt: DateTime.utc(2026, 10, 6, 15, 20),
      document: '52998224725',
      fuelName: 'Gasolina comum',
      liters: Decimal.parse('38.20'),
      amount: Decimal.parse('240.28'),
      unitPrice: Decimal.parse('6.29'),
    ),
    SaleRow(
      saleNumber: '1002',
      soldAt: DateTime.utc(2026, 10, 7, 12),
      document: null,
      fuelName: 'Etanol',
      liters: Decimal.parse('10'),
      amount: Decimal.parse('43.90'),
      unitPrice: null,
    ),
  ],
);

void main() {
  late MockSupabaseClient client;
  late MockFunctionsClient functions;
  late List<Uri> requests;

  setUp(() {
    client = MockSupabaseClient();
    functions = MockFunctionsClient();
    requests = [];
    when(() => client.functions).thenReturn(functions);
    when(() => client.rest).thenReturn(
      PostgrestClient(
        'https://station.test/rest/v1',
        httpClient: MockClient((request) async {
          requests.add(request.url);

          return http.Response(
            '[${_json(summary)}]',
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
  });

  test('sends the rows of the spreadsheet to import-sales and returns the '
      'summary (sd34, RF44)', () async {
    when(() => functions.invoke('import-sales', body: any(named: 'body')))
        .thenAnswer(
          (_) async => const FunctionResponse(status: 201, data: summary),
        );

    final result = await SupabaseSalesImportRepository(client).import(sheet);

    final body =
        verify(
              () => functions.invoke(
                'import-sales',
                body: captureAny(named: 'body'),
              ),
            ).captured.single
            as Map<String, Object?>;

    expect(body, {
      'file_name': 'vendas-outubro.xlsx',
      'rows': [
        {
          'sale_number': '1001',
          'sold_at': '2026-10-06T15:20:00.000Z',
          'document': '52998224725',
          'fuel': 'Gasolina comum',
          'liters': '38.2',
          'amount': '240.28',
          'unit_price': '6.29',
        },
        {
          'sale_number': '1002',
          'sold_at': '2026-10-07T12:00:00.000Z',
          'document': null,
          'fuel': 'Etanol',
          'liters': '10',
          'amount': '43.9',
          'unit_price': null,
        },
      ],
    });
    expect(result.fileName, 'vendas-outubro.xlsx');
    expect(result.periodStart, DateTime.utc(2026, 9, 28, 11));
    expect(result.periodEnd, DateTime.utc(2026, 10, 12, 1));
    expect(result.eligibleCount, 312);
    expect(result.uncreditedCount, 401);
    expect(result.ignoredCount, 571);
    expect(result.importedAt, DateTime.utc(2026, 10, 14, 11, 40));
  });

  test('tells the fuels that are not registered', () async {
    when(() => functions.invoke('import-sales', body: any(named: 'body')))
        .thenThrow(
          const FunctionException(
            status: 422,
            details: {
              'reason': 'unknown_fuels',
              'fuels': ['Diesel S10', 'GNV'],
            },
          ),
        );

    await expectLater(
      SupabaseSalesImportRepository(client).import(sheet),
      throwsA(
        isA<UnknownFuels>().having((error) => error.names, 'names', [
          'Diesel S10',
          'GNV',
        ]),
      ),
    );
  });

  test('passes on any other failure of the server', () async {
    when(() => functions.invoke('import-sales', body: any(named: 'body')))
        .thenThrow(const FunctionException(status: 500));

    await expectLater(
      SupabaseSalesImportRepository(client).import(sheet),
      throwsA(isA<FunctionException>()),
    );
  });

  test('lists the last five imports from the newest (T42)', () async {
    final imports = await SupabaseSalesImportRepository(client).recentImports();

    expect(requests.single.path, '/rest/v1/sales_imports');
    expect(requests.single.queryParameters, {
      'select': '*',
      'order': 'imported_at.desc.nullslast',
      'limit': '5',
    });
    expect(imports.single.eligibleCount, 312);
  });
}

String _json(Map<String, Object?> map) {
  return '{${map.entries.map((entry) => '"${entry.key}": ${entry.value is String ? '"${entry.value}"' : entry.value}').join(', ')}}';
}
