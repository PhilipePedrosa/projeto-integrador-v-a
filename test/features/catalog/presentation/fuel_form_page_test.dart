import 'package:conecta/core/domain/fuel.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/presentation/fuel_form_cubit.dart';
import 'package:conecta/features/catalog/presentation/fuel_form_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late FakeCatalogRepository repository;
  late int finished;

  Future<void> pumpPage(
    WidgetTester tester, {
    Fuel? editing,
    CupertinoThemeData? theme,
  }) async {
    repository = FakeCatalogRepository();
    finished = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => FuelFormCubit(
            manageCatalog: ManageCatalog(repository),
            fuel: editing,
          ),
          child: FuelFormPage(onDone: () => finished++),
        ),
      ),
    );
  }

  EditableText field(WidgetTester tester, String label) {
    return tester.widget<EditableText>(
      find.descendant(
        of: find.widgetWithText(CupertinoTextFormFieldRow, label),
        matching: find.byType(EditableText),
      ),
    );
  }

  testWidgets('asks for the name, the price per liter and the points per '
      'liter of a new fuel (T40)', (tester) async {
    await pumpPage(tester);

    expect(find.text('Novo combustível'), findsOneWidget);
    expect(
      field(tester, 'Preço por litro').keyboardType,
      const TextInputType.numberWithOptions(decimal: true),
    );
    expect(
      field(tester, 'Pontos por litro').keyboardType,
      const TextInputType.numberWithOptions(decimal: true),
    );
    expect(find.text('Excluir combustível'), findsNothing);
  });

  testWidgets('saves the fuel and finishes', (tester) async {
    await pumpPage(tester);

    await tester.fill('Nome', 'Etanol');
    await tester.fill('Preço por litro', '4,59');
    await tester.fill('Pontos por litro', '1');
    await tester.tapButton('Salvar');

    expect(repository.savedFuels.single.name, 'Etanol');
    expect(finished, 1);
  });

  testWidgets('shows the error below the field', (tester) async {
    await pumpPage(tester);

    await tester.fill('Nome', 'Etanol');
    await tester.fill('Preço por litro', '0');
    await tester.fill('Pontos por litro', '1');
    await tester.tapButton('Salvar');

    expect(
      find.text('Informe um preço maior que zero, com até duas casas.'),
      findsOneWidget,
    );
    expect(finished, 0);
  });

  group('deletion (RN64)', () {
    Future<void> askToDelete(WidgetTester tester) async {
      await pumpPage(tester, editing: fuel('Etanol', '4.59'));
      await tester.tapButton('Excluir combustível');
    }

    testWidgets('asks for the confirmation before deleting', (tester) async {
      await askToDelete(tester);

      expect(find.text('Excluir combustível?'), findsOneWidget);
      expect(repository.deletedFuels, isEmpty);
    });

    testWidgets('deletes nothing when the administrator does not confirm '
        '(HU17 criterion 3)', (tester) async {
      await askToDelete(tester);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(repository.deletedFuels, isEmpty);
      expect(finished, 0);
    });

    testWidgets('deletes the fuel after the confirmation', (tester) async {
      await askToDelete(tester);

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(repository.deletedFuels, ['id-Etanol']);
      expect(finished, 1);
    });
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, editing: fuel('Etanol', '4.59'), theme: theme);

      await tester.fill('Nome', ' ');
      await tester.tapButton('Salvar');

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
