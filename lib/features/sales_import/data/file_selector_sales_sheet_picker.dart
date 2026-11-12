import 'package:conecta/features/sales_import/domain/picked_sheet.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet_picker.dart';
import 'package:file_selector/file_selector.dart';

class FileSelectorSalesSheetPicker implements SalesSheetPicker {
  const FileSelectorSalesSheetPicker({this._open = _openSpreadsheet});

  static const _spreadsheets = XTypeGroup(
    label: 'Planilhas',
    extensions: ['csv', 'xlsx'],
    uniformTypeIdentifiers: [
      'public.comma-separated-values-text',
      'org.openxmlformats.spreadsheetml.sheet',
    ],
    mimeTypes: [
      'text/csv',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    ],
  );

  final Future<XFile?> Function() _open;

  @override
  Future<PickedSheet?> pick() async {
    final file = await _open();

    return file == null
        ? null
        : PickedSheet(name: file.name, bytes: await file.readAsBytes());
  }

  // coverage:ignore-start
  static Future<XFile?> _openSpreadsheet() {
    return openFile(acceptedTypeGroups: const [_spreadsheets]);
  }
  // coverage:ignore-end
}
