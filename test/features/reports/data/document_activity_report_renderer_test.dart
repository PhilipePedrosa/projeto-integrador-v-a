import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:conecta/features/reports/data/document_activity_report_renderer.dart';
import 'package:conecta/features/reports/domain/report_format.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

import '../../../support/reports_fakes.dart';

void main() {
  const renderer = DocumentActivityReportRenderer();
  final november = ReportPeriod(
    start: DateTime(2026, 11),
    end: DateTime(2026, 11, 30),
  );

  List<List<String>> sheetRows(List<int> bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final sheet = archive.findFile('xl/worksheets/sheet1.xml')!;
    final document = XmlDocument.parse(utf8.decode(sheet.content as List<int>));

    return [
      for (final row in document.findAllElements('row'))
        [for (final cell in row.findElements('c')) cell.innerText],
    ];
  }

  test('writes a PDF document (HU36 criterion 1)', () async {
    final bytes = await renderer.render(
      november,
      sampleActivity,
      ReportFormat.pdf,
    );

    expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
  });

  test('writes one line for each movement in the spreadsheet (HU36 '
      'criterion 2)', () async {
    final bytes = await renderer.render(
      november,
      sampleActivity,
      ReportFormat.xlsx,
    );

    expect(sheetRows(bytes), [
      [
        'Data e hora',
        'Tipo',
        'Cliente',
        'Operador',
        'Itens',
        'Combustível',
        'Litros',
        'Pontos',
      ],
      [
        '03/11/2026 às 8h15',
        'Abastecimento',
        'Maria Souza',
        '',
        '',
        'Gasolina comum',
        '38.20',
        '38.20',
      ],
      [
        '20/11/2026 às 14h32',
        'Resgate',
        'Maria Souza',
        'João Pereira',
        '2× Lavagem simples',
        '',
        '',
        '160.00',
      ],
    ]);
  });

  test(
    'the spreadsheet has the parts that a spreadsheet program needs',
    () async {
      final bytes = await renderer.render(
        november,
        sampleActivity,
        ReportFormat.xlsx,
      );
      final names = ZipDecoder().decodeBytes(bytes).files.map((f) => f.name);

      expect(
        names,
        containsAll([
          '[Content_Types].xml',
          '_rels/.rels',
          'xl/workbook.xml',
          'xl/_rels/workbook.xml.rels',
          'xl/worksheets/sheet1.xml',
        ]),
      );
    },
  );
}
