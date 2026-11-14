import 'package:conecta/features/sales_import/domain/picked_sheet.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet.dart';

abstract interface class SalesSheetReader {
  SalesSheet read(PickedSheet file);
}
