import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/reports/domain/activity_entry.dart';
import 'package:conecta/features/reports/domain/activity_report_renderer.dart';
import 'package:conecta/features/reports/domain/report_format.dart';
import 'package:conecta/features/reports/domain/report_period.dart';
import 'package:decimal/decimal.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:xml/xml.dart';

class DocumentActivityReportRenderer implements ActivityReportRenderer {
  const DocumentActivityReportRenderer();

  static const _title = 'Relatório de movimentação';
  static const _headers = [
    'Data e hora',
    'Tipo',
    'Cliente',
    'Operador',
    'Itens',
    'Combustível',
    'Litros',
    'Pontos',
  ];
  static const _kinds = {
    ActivityKind.refueling: 'Abastecimento',
    ActivityKind.redemption: 'Resgate',
  };

  @override
  Future<List<int>> render(
    ReportPeriod period,
    List<ActivityEntry> entries,
    ReportFormat format,
  ) {
    return switch (format) {
      ReportFormat.pdf => _pdf(period, entries),
      ReportFormat.xlsx => Future.value(_xlsx(entries)),
    };
  }

  static List<Object?> _cells(ActivityEntry entry) {
    return [
      formatDateTime(entry.occurredAt.toLocal()),
      _kinds[entry.kind],
      entry.customer,
      entry.operator,
      entry.items,
      entry.fuel,
      entry.liters,
      entry.points,
    ];
  }

  static Future<List<int>> _pdf(
    ReportPeriod period,
    List<ActivityEntry> entries,
  ) {
    final document = pw.Document(title: _title, author: 'Conecta Hot Petro')
      ..addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4.landscape,
          build: (context) => [
            pw.Header(level: 0, text: _title),
            pw.Paragraph(
              text:
                  'Período: ${formatDate(period.start)} a '
                  '${formatDate(period.end)}',
            ),
            pw.TableHelper.fromTextArray(
              headers: _headers,
              data: [
                for (final entry in entries)
                  [
                    for (final cell in _cells(entry))
                      cell is Decimal ? formatDecimal(cell) : cell ?? '',
                  ],
              ],
              cellStyle: const pw.TextStyle(fontSize: 9),
              headerStyle: pw.TextStyle(
                fontSize: 9,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      );

    return document.save();
  }

  static List<int> _xlsx(List<ActivityEntry> entries) {
    final archive = Archive()
      ..addFile(ArchiveFile.string('[Content_Types].xml', _contentTypes))
      ..addFile(ArchiveFile.string('_rels/.rels', _rootRelations))
      ..addFile(ArchiveFile.string('xl/workbook.xml', _workbook))
      ..addFile(
        ArchiveFile.string('xl/_rels/workbook.xml.rels', _workbookRelations),
      )
      ..addFile(
        ArchiveFile.bytes(
          'xl/worksheets/sheet1.xml',
          utf8.encode(_sheet(entries)),
        ),
      );

    return ZipEncoder().encodeBytes(archive);
  }

  static String _sheet(List<ActivityEntry> entries) {
    final builder = XmlBuilder()
      ..processing('xml', 'version="1.0" encoding="UTF-8"');

    builder.element(
      'worksheet',
      namespaceUris: {null: _mainNamespace},
      nest: () => builder.element(
        'sheetData',
        nest: () {
          _row(builder, _headers);

          for (final entry in entries) {
            _row(builder, _cells(entry));
          }
        },
      ),
    );

    return builder.buildDocument().toXmlString();
  }

  static void _row(XmlBuilder builder, List<Object?> cells) {
    builder.element(
      'row',
      nest: () {
        for (final cell in cells) {
          if (cell is Decimal) {
            builder.element(
              'c',
              attributes: {'t': 'n'},
              nest: () => builder.element('v', nest: cell.toStringAsFixed(2)),
            );
          } else {
            builder.element(
              'c',
              attributes: {'t': 'inlineStr'},
              nest: () => builder.element(
                'is',
                nest: () => builder.element('t', nest: '${cell ?? ''}'),
              ),
            );
          }
        }
      },
    );
  }

  static const _mainNamespace =
      'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  static const _contentTypes =
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" '
      'ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/'
      'vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/'
      'vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      '</Types>';
  static const _rootRelations =
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<Relationships '
      'xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/'
      'officeDocument/2006/relationships/officeDocument" '
      'Target="xl/workbook.xml"/>'
      '</Relationships>';
  static const _workbook =
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<workbook xmlns="$_mainNamespace" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/'
      'relationships">'
      '<sheets><sheet name="Movimentação" sheetId="1" r:id="rId1"/></sheets>'
      '</workbook>';
  static const _workbookRelations =
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<Relationships '
      'xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/'
      'officeDocument/2006/relationships/worksheet" '
      'Target="worksheets/sheet1.xml"/>'
      '</Relationships>';
}
