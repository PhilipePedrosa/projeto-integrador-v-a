import 'dart:typed_data';

import 'package:conecta/features/sales_import/data/file_picker_sales_sheet_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';

final class FakePlatformFile extends PlatformFile {
  FakePlatformFile(this.name, this.bytes);

  @override
  final String name;
  final Uint8List bytes;

  @override
  Uri get uri => Uri.file('/tmp/$name');

  @override
  Never get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => bytes.length;

  @override
  Future<int?> length() async => bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(bytes);
}

void main() {
  test('reads the name and the bytes of the chosen spreadsheet', () async {
    final picker = FilePickerSalesSheetPicker(
      pick: () async =>
          FakePlatformFile('vendas.csv', Uint8List.fromList([1, 2])),
    );

    final sheet = await picker.pick();

    expect(sheet?.name, 'vendas.csv');
    expect(sheet?.bytes, [1, 2]);
  });

  test('returns nothing when the administrator gives up', () async {
    final picker = FilePickerSalesSheetPicker(pick: () async => null);

    expect(await picker.pick(), isNull);
  });
}
