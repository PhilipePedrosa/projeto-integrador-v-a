import 'package:conecta/features/sales_import/domain/sale_row.dart';

class SalesSheet {
  const SalesSheet({required this.fileName, required this.rows});

  final String fileName;
  final List<SaleRow> rows;

  DateTime get periodStart {
    return rows.map((row) => row.soldAt).reduce(_earlier);
  }

  DateTime get periodEnd {
    return rows.map((row) => row.soldAt).reduce(_later);
  }

  static DateTime _earlier(DateTime first, DateTime second) {
    return first.isBefore(second) ? first : second;
  }

  static DateTime _later(DateTime first, DateTime second) {
    return first.isAfter(second) ? first : second;
  }
}
