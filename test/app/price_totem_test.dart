import 'package:conecta/app/attendant_tab_bar.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_dependencies.dart';
import '../support/catalog_fakes.dart';

void main() {
  for (final (name, tabBar) in [
    ('customer', const CustomerTabBar()),
    ('attendant', const AttendantTabBar()),
  ]) {
    testWidgets('HU16 criterion 1: the $name opens the Totem tab and sees the '
        'price per liter of each fuel and the latest update', (tester) async {
      await tester.pumpWidget(
        withDependencies(
          fakeDependencies(
            catalogRepository: FakeCatalogRepository([
              fuel('Etanol', '4.59', updatedAt: DateTime(2026, 10, 27, 9, 10)),
              fuel('Gasolina comum', '6.49'),
            ]),
          ),
          CupertinoApp(home: tabBar),
        ),
      );

      await tester.tap(find.text('Totem').last);
      await tester.pumpAndSettle();

      expect(find.text('Totem de preços'), findsOneWidget);
      expect(find.text(r'R$ 4,59'), findsOneWidget);
      expect(find.text(r'R$ 6,49'), findsOneWidget);
      expect(find.text('Atualizado em 27/10/2026 às 9h10'), findsOneWidget);
    });
  }
}
