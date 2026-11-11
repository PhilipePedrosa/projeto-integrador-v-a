import 'package:conecta/features/sales_import/domain/sale_row.dart';
import 'package:conecta/features/sales_import/domain/sales_sheet.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  SaleRow sale(DateTime soldAt) {
    return SaleRow(
      saleNumber: '${soldAt.millisecondsSinceEpoch}',
      soldAt: soldAt,
      document: '52998224725',
      fuelName: 'Gasolina comum',
      liters: Decimal.parse('38.20'),
      amount: Decimal.parse('240.28'),
      unitPrice: null,
    );
  }

  test('finds the period of the sales in any order (T42)', () {
    final sheet = SalesSheet(
      fileName: 'vendas-outubro.xlsx',
      rows: [
        sale(DateTime.utc(2026, 10, 6, 15)),
        sale(DateTime.utc(2026, 9, 28, 11)),
        sale(DateTime.utc(2026, 10, 12, 1)),
      ],
    );

    expect(sheet.periodStart, DateTime.utc(2026, 9, 28, 11));
    expect(sheet.periodEnd, DateTime.utc(2026, 10, 12, 1));
  });
}
