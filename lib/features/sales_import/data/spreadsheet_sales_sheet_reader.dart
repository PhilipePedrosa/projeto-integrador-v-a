import 'dart:convert';

import 'package:conecta/core/domain/parse_document.dart';
import 'package:conecta/features/sales_import/data/sales_sheet_layout.dart';
import 'package:conecta/features/sales_import/data/xlsx_rows.dart';
import 'package:conecta/features/sales_import/domain/picked_sheet.dart';
import 'package:conecta/features/sales_import/domain/sale_row.dart';
import 'package:conecta/features/sales_import/domain/sales_import_errors.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet_reader.dart';
import 'package:decimal/decimal.dart';
import 'package:xml/xml.dart';

class SpreadsheetSalesSheetReader implements SalesSheetReader {
  const SpreadsheetSalesSheetReader();

  static const _brasiliaOffset = Duration(hours: 3);
  static final _excelEpoch = DateTime.utc(1899, 12, 30);
  static final _dateTime = RegExp(
    r'^(\d{2})/(\d{2})/(\d{4}) (\d{2}):(\d{2})(?::(\d{2}))?$',
  );
  static final _accents = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'e',
    'ê': 'e',
    'í': 'i',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ç': 'c',
  };

  @override
  SalesSheet read(PickedSheet file) {
    final rows = _rows(file);
    final columns = _columns(rows.firstOrNull ?? const []);
    final sales = [
      for (final (index, row) in rows.skip(1).indexed)
        if (row.any((cell) => cell.trim().isNotEmpty))
          _sale(row, columns, line: index + 2),
    ];

    if (sales.isEmpty) {
      throw const UnreadableSheet('A planilha não tem nenhuma venda.');
    }

    return SalesSheet(fileName: file.name, rows: sales);
  }

  static List<List<String>> _rows(PickedSheet file) {
    final extension = file.name.split('.').last.toLowerCase();

    try {
      return switch (extension) {
        'csv' => _csvRows(utf8.decode(file.bytes)),
        'xlsx' => xlsxRows(file.bytes),
        _ => throw const UnreadableSheet(
          'Escolha uma planilha em CSV ou XLSX.',
        ),
      };
    } on FormatException {
      throw const UnreadableSheet('Não foi possível ler a planilha.');
    } on XmlException {
      throw const UnreadableSheet('Não foi possível ler a planilha.');
    }
  }

  static List<List<String>> _csvRows(String text) {
    final lines = const LineSplitter().convert(text);
    final separator = lines.first.contains(';') ? ';' : ',';

    return [for (final line in lines) line.split(separator)];
  }

  static Map<SalesColumn, int> _columns(List<String> header) {
    final normalized = header.map(_normalize).toList();
    final columns = <SalesColumn, int>{};

    for (final column in SalesColumn.values) {
      final index = normalized.indexWhere(column.headers.contains);

      if (index >= 0) {
        columns[column] = index;
      } else if (!column.isOptional) {
        throw UnreadableSheet('A planilha não tem a coluna "${column.label}".');
      }
    }

    return columns;
  }

  static SaleRow _sale(
    List<String> row,
    Map<SalesColumn, int> columns, {
    required int line,
  }) {
    T? read<T>(SalesColumn column, T? Function(String text) parse) {
      final index = columns[column];
      final text = index == null || index >= row.length
          ? ''
          : row[index].trim();

      if (text.isEmpty) {
        return null;
      }

      return parse(text) ??
          (throw UnreadableSheet(
            'A linha $line tem um valor inválido na coluna "${column.label}".',
          ));
    }

    T required<T>(SalesColumn column, T? Function(String text) parse) {
      return read(column, parse) ??
          (throw UnreadableSheet(
            'A linha $line não tem valor na coluna "${column.label}".',
          ));
    }

    return SaleRow(
      saleNumber: required(SalesColumn.saleNumber, _saleNumber),
      soldAt: required(SalesColumn.soldAt, _soldAt),
      document: read(SalesColumn.document, (text) => parseDocument(text).value),
      fuelName: required(SalesColumn.fuel, (text) => text),
      liters: required(SalesColumn.liters, _decimal),
      amount: required(SalesColumn.amount, _decimal),
      unitPrice: read(SalesColumn.unitPrice, _decimal),
    );
  }

  static String _saleNumber(String text) {
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  static DateTime? _soldAt(String text) {
    if (_dateTime.firstMatch(text) case final match?) {
      final [day, month, year, hour, minute] = [
        for (var group = 1; group <= 5; group++) int.parse(match[group]!),
      ];

      return DateTime.utc(
        year,
        month,
        day,
        hour,
        minute,
        int.parse(match[6] ?? '0'),
      ).add(_brasiliaOffset);
    }

    final serial = double.tryParse(text);

    if (serial == null) {
      return null;
    }

    final seconds = (serial * Duration.secondsPerDay).round();

    return _excelEpoch.add(Duration(seconds: seconds) + _brasiliaOffset);
  }

  static Decimal? _decimal(String text) {
    final normalized = text.contains(',')
        ? text.replaceAll('.', '').replaceAll(',', '.')
        : text;
    final value = Decimal.tryParse(normalized);

    return value != null && value > Decimal.zero ? value : null;
  }

  static String _normalize(String header) {
    return header
        .trim()
        .toLowerCase()
        .split('')
        .map((letter) => _accents[letter] ?? letter)
        .join();
  }
}
