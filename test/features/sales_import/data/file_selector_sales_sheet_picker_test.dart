import 'dart:typed_data';

import 'package:conecta/features/sales_import/data/file_selector_sales_sheet_picker.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the name and the bytes of the chosen spreadsheet', () async {
    final picker = FileSelectorSalesSheetPicker(
      open: () async => XFile.fromData(
        Uint8List.fromList([1, 2]),
        name: 'vendas.csv',
        path: '/tmp/vendas.csv',
      ),
    );

    final sheet = await picker.pick();

    expect(sheet?.name, 'vendas.csv');
    expect(sheet?.bytes, [1, 2]);
  });

  test('returns nothing when the administrator gives up', () async {
    final picker = FileSelectorSalesSheetPicker(open: () async => null);

    expect(await picker.pick(), isNull);
  });
}
