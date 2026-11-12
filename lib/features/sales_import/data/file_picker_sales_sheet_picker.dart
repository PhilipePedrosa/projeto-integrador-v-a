import 'package:conecta/features/sales_import/domain/picked_sheet.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet_picker.dart';
import 'package:file_picker/file_picker.dart';

class FilePickerSalesSheetPicker implements SalesSheetPicker {
  const FilePickerSalesSheetPicker({this._pick = _pickSpreadsheet});

  final Future<PlatformFile?> Function() _pick;

  @override
  Future<PickedSheet?> pick() async {
    final file = await _pick();

    return file == null
        ? null
        : PickedSheet(name: file.name, bytes: await file.readAsBytes());
  }

  // coverage:ignore-start
  static Future<PlatformFile?> _pickSpreadsheet() {
    return FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'xlsx'],
    );
  }
  // coverage:ignore-end
}
