import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

List<List<String>> xlsxRows(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final sheet =
      archive.files
          .where((file) => file.name.startsWith('xl/worksheets/sheet'))
          .toList()
        ..sort((first, second) => first.name.compareTo(second.name));

  if (sheet.isEmpty) {
    throw const FormatException('The file has no worksheet.');
  }

  final strings = _sharedStrings(archive.findFile('xl/sharedStrings.xml'));
  final document = XmlDocument.parse(_text(sheet.first));

  return [
    for (final row in document.findAllElements('row')) _cells(row, strings),
  ];
}

List<String> _sharedStrings(ArchiveFile? file) {
  if (file == null) {
    return const [];
  }

  final document = XmlDocument.parse(_text(file));

  return [
    for (final item in document.findAllElements('si'))
      item.findAllElements('t').map((text) => text.innerText).join(),
  ];
}

String _text(ArchiveFile file) => utf8.decode(file.content);

List<String> _cells(XmlElement row, List<String> strings) {
  final cells = <String>[];

  for (final cell in row.findElements('c')) {
    final column = _columnIndex(cell.getAttribute('r') ?? '');

    while (cells.length < column) {
      cells.add('');
    }

    cells.add(_value(cell, strings));
  }

  return cells;
}

String _value(XmlElement cell, List<String> strings) {
  final value = cell.getElement('v')?.innerText ?? '';

  return switch (cell.getAttribute('t')) {
    's' => strings[int.parse(value)],
    'inlineStr' =>
      cell.findAllElements('t').map((text) => text.innerText).join(),
    _ => value,
  };
}

int _columnIndex(String reference) {
  var index = 0;

  for (final unit in reference.codeUnits.takeWhile((unit) => unit >= 65)) {
    index = index * 26 + unit - 64;
  }

  return index - 1;
}
