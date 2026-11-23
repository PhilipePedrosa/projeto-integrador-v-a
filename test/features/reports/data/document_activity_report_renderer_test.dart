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

  test('the parts of the spreadsheet follow the Office Open XML package, so '
      'that a spreadsheet program opens it (HU36 criterion 2)', () async {
    final archive = ZipDecoder().decodeBytes(
      await renderer.render(november, sampleActivity, ReportFormat.xlsx),
    );
    String part(String name) {
      return utf8.decode(archive.findFile(name)!.content as List<int>);
    }

    const officeDocument =
        'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
    const spreadsheet =
        'application/vnd.openxmlformats-officedocument.spreadsheetml';

    for (final name in [
      '[Content_Types].xml',
      '_rels/.rels',
      'xl/workbook.xml',
      'xl/_rels/workbook.xml.rels',
      'xl/worksheets/sheet1.xml',
    ]) {
      expect(
        part(name),
        startsWith('<?xml version="1.0" encoding="UTF-8"?>'),
        reason: name,
      );
    }

    final types = XmlDocument.parse(part('[Content_Types].xml')).rootElement;

    expect(types.name.local, 'Types');
    expect(
      {
        for (final element in types.findElements('Default'))
          element.getAttribute('Extension'): element.getAttribute(
            'ContentType',
          ),
      },
      {
        'rels': 'application/vnd.openxmlformats-package.relationships+xml',
        'xml': 'application/xml',
      },
    );
    expect(
      {
        for (final element in types.findElements('Override'))
          element.getAttribute('PartName'): element.getAttribute('ContentType'),
      },
      {
        '/xl/workbook.xml': '$spreadsheet.sheet.main+xml',
        '/xl/worksheets/sheet1.xml': '$spreadsheet.worksheet+xml',
      },
    );

    final root = XmlDocument.parse(part('_rels/.rels')).rootElement
        .findElements('Relationship')
        .single;

    expect(root.getAttribute('Type'), '$officeDocument/officeDocument');
    expect(root.getAttribute('Target'), 'xl/workbook.xml');

    final workbook = XmlDocument.parse(part('xl/workbook.xml')).rootElement;
    final sheet = workbook.findAllElements('sheet').single;

    expect(workbook.name.local, 'workbook');
    expect(sheet.getAttribute('name'), 'Movimentação');
    expect(sheet.getAttribute('r:id'), 'rId1');

    final worksheet = XmlDocument.parse(part('xl/_rels/workbook.xml.rels'))
        .rootElement
        .findElements('Relationship')
        .single;

    expect(worksheet.getAttribute('Id'), 'rId1');
    expect(worksheet.getAttribute('Type'), '$officeDocument/worksheet');
    expect(worksheet.getAttribute('Target'), 'worksheets/sheet1.xml');
    expect(
      XmlDocument.parse(part('xl/worksheets/sheet1.xml'))
          .rootElement
          .namespaceUri,
      'http://schemas.openxmlformats.org/spreadsheetml/2006/main',
    );
  });
}
