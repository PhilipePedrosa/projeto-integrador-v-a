import 'package:conecta/features/sales_import/domain/picked_sheet.dart';

abstract interface class SalesSheetPicker {
  Future<PickedSheet?> pick();
}
