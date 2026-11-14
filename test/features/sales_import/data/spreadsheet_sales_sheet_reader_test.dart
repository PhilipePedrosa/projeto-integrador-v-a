import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:conecta/features/sales_import/data/spreadsheet_sales_sheet_reader.dart';
import 'package:conecta/features/sales_import/domain/picked_sheet.dart';
import 'package:conecta/features/sales_import/domain/sales_import_errors.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

PickedSheet csv(String text, {String name = 'vendas.csv'}) {
  return PickedSheet(name: name, bytes: Uint8List.fromList(utf8.encode(text)));
}

PickedSheet xlsx(List<List<Object?>> rows) {
  final strings = <String>[];
  final sheetRows = StringBuffer();

  for (final (rowIndex, row) in rows.indexed) {
    sheetRows.write('<row r="${rowIndex + 1}">');

    for (final (column, value) in row.indexed) {
      final reference = '${String.fromCharCode(65 + column)}${rowIndex + 1}';

      switch (value) {
        case null:
          break;
        case final num number:
          sheetRows.write('<c r="$reference"><v>$number</v></c>');
        case final String text:
          strings.add(text);
          sheetRows.write(
            '<c r="$reference" t="s"><v>${strings.length - 1}</v></c>',
          );
      }
    }

    sheetRows.write('</row>');
  }

  final archive = Archive()
    ..add(
      ArchiveFile.string(
        'xl/worksheets/sheet1.xml',
        '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
            '<sheetData>$sheetRows</sheetData></worksheet>',
      ),
    )
    ..add(
      ArchiveFile.string(
        'xl/sharedStrings.xml',
        '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
            '${strings.map((text) => '<si><t>$text</t></si>').join()}</sst>',
      ),
    );

  return PickedSheet(
    name: 'vendas-outubro.xlsx',
    bytes: Uint8List.fromList(ZipEncoder().encode(archive)),
  );
}

const header = 'Venda;Data;CPF/CNPJ;Combustível;Litros;Valor;Preço unitário';

void main() {
  const reader = SpreadsheetSalesSheetReader();

  test('reads the sales of a CSV file, with the hour of Brasília (RN44)', () {
    final sheet = reader.read(
      csv(
        '$header\n'
        '1001;06/10/2026 12:20;529.982.247-25;Gasolina comum;38,20;240,28;6,29\n'
        '1002;07/10/2026 09:05:30;12.abc.345/01de-35;Etanol;1.050,5;4.611,70;\n'
        '1003;08/10/2026 18:00;;Etanol;10;43,90;\n',
      ),
    );
    final [first, second, third] = sheet.rows;

    expect(sheet.fileName, 'vendas.csv');
    expect(first.saleNumber, '1001');
    expect(first.soldAt, DateTime.utc(2026, 10, 6, 15, 20));
    expect(first.document, '52998224725');
    expect(first.fuelName, 'Gasolina comum');
    expect(first.liters, Decimal.parse('38.20'));
    expect(first.amount, Decimal.parse('240.28'));
    expect(first.unitPrice, Decimal.parse('6.29'));
    expect(second.soldAt, DateTime.utc(2026, 10, 7, 12, 5, 30));
    expect(second.document, '12ABC34501DE35');
    expect(second.liters, Decimal.parse('1050.5'));
    expect(second.unitPrice, isNull);
    expect(third.document, isNull);
  });

  for (final name in ['vendas-exemplo.csv', 'vendas-exemplo.xlsx']) {
    test('reads the sample spreadsheet $name, whose quantity column is not '
        'the liters (PD01)', () {
      final sheet = reader.read(
        PickedSheet(
          name: name,
          bytes: File('test/fixtures/sales/$name').readAsBytesSync(),
        ),
      );
      final first = sheet.rows.first;

      expect(sheet.rows, hasLength(6));
      expect(first.saleNumber, '1001');
      expect(first.soldAt, DateTime.utc(2026, 10, 6, 15, 20));
      expect(first.document, '52998224725');
      expect(first.fuelName, 'Gasolina comum');
      expect(first.liters, Decimal.parse('38.20'));
      expect(first.amount, Decimal.parse('240.28'));
      expect(first.unitPrice, isNull);
      expect(sheet.rows[1].document, '12ABC34501DE35');
      expect(sheet.rows[2].document, isNull);
      expect(sheet.periodStart, DateTime.utc(2026, 9, 28, 11));
      expect(sheet.periodEnd, DateTime.utc(2026, 10, 10, 10, 40));
    });
  }

  test('accepts the comma as the separator of a CSV file', () {
    final sheet = reader.read(
      csv(
        'Venda,Data,CPF/CNPJ,Combustível,Litros,Valor\n'
        '1001,06/10/2026 12:20,52998224725,Gasolina comum,38.20,240.28\n',
      ),
    );

    expect(sheet.rows.single.liters, Decimal.parse('38.20'));
    expect(sheet.rows.single.unitPrice, isNull);
  });

  test('reads the sales of an XLSX file, with the date as a number', () {
    final sheet = reader.read(
      xlsx([
        ['Venda', 'Data', 'CPF/CNPJ', 'Combustível', 'Litros', 'Valor'],
        [1001, 46301.5138888889, '52998224725', 'Gasolina comum', 38.2, 240.28],
        ['1002', '07/10/2026 09:05', null, 'Etanol', 10, 43.9],
      ]),
    );
    final [first, second] = sheet.rows;

    expect(sheet.fileName, 'vendas-outubro.xlsx');
    expect(first.saleNumber, '1001');
    expect(first.soldAt, DateTime.utc(2026, 10, 6, 15, 20));
    expect(first.liters, Decimal.parse('38.2'));
    expect(second.document, isNull);
    expect(second.soldAt, DateTime.utc(2026, 10, 7, 12, 5));
  });

  test('reads a row whose last empty cells are missing', () {
    final sheet = reader.read(
      csv('$header\n1001;06/10/2026 12:20;;Etanol;10;43,90\n'),
    );

    expect(sheet.rows.single.unitPrice, isNull);
  });

  test('ignores the columns it does not know, even when the row is short', () {
    final sheet = reader.read(
      csv(
        'Venda;Data;CPF/CNPJ;Combustível;Litros;Valor;Observação;'
        'Preço unitário\n'
        '1001;06/10/2026 12:20;;Etanol;10;43,90\n',
      ),
    );

    expect(sheet.rows.single.amount, Decimal.parse('43.90'));
    expect(sheet.rows.single.unitPrice, isNull);
  });

  test('tells the line and the column without the required value', () {
    expect(
      () => reader.read(csv('$header\n1001;06/10/2026 12:20;;Etanol;10\n')),
      throwsA(
        isA<UnreadableSheet>().having(
          (error) => error.message,
          'message',
          'A linha 2 não tem valor na coluna "Valor".',
        ),
      ),
    );
  });

  test('tells the column that the spreadsheet lacks', () {
    expect(
      () => reader.read(csv('Venda;Data;CPF/CNPJ;Litros;Valor\n')),
      throwsA(
        isA<UnreadableSheet>().having(
          (error) => error.message,
          'message',
          'A planilha não tem a coluna "Combustível".',
        ),
      ),
    );
  });

  test('tells the line and the column of an invalid value', () {
    expect(
      () => reader.read(
        csv('$header\n1001;06/10/2026 12:20;;Etanol;dez;43,90;\n'),
      ),
      throwsA(
        isA<UnreadableSheet>().having(
          (error) => error.message,
          'message',
          'A linha 2 tem um valor inválido na coluna "Litros".',
        ),
      ),
    );
    expect(
      () => reader.read(csv('$header\n1001;2026-10-06;;Etanol;10;43,90;\n')),
      throwsA(isA<UnreadableSheet>()),
    );
  });

  test('refuses a file that is not a CSV or an XLSX', () {
    expect(
      () => reader.read(csv('qualquer', name: 'vendas.pdf')),
      throwsA(
        isA<UnreadableSheet>().having(
          (error) => error.message,
          'message',
          'Escolha uma planilha em CSV ou XLSX.',
        ),
      ),
    );
    expect(
      () => reader.read(csv('não é zip', name: 'vendas.xlsx')),
      throwsA(isA<UnreadableSheet>()),
    );
  });

  test('refuses a spreadsheet without sales', () {
    expect(
      () => reader.read(csv('$header\n')),
      throwsA(
        isA<UnreadableSheet>().having(
          (error) => error.message,
          'message',
          'A planilha não tem nenhuma venda.',
        ),
      ),
    );
  });
}
