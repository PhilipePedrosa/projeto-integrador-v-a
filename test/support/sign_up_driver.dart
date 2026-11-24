import 'package:conecta/core/presentation/components/bar_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

extension SignUpDriver on WidgetTester {
  Future<void> fill(String label, String text) async {
    final field = find.descendant(
      of: find.widgetWithText(CupertinoTextFormFieldRow, label),
      matching: find.byType(EditableText),
    );

    await _reveal(field);
    await tap(field);
    await pump();
    await enterText(field, text);
    await pump();
  }

  Future<void> tapButton(String label) async {
    final button = find.ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate(
        (widget) => widget is CupertinoButton || widget is BarButton,
      ),
    );

    FocusManager.instance.primaryFocus?.unfocus();
    await pumpAndSettle();
    await _reveal(button);
    await tap(button);
    await pumpAndSettle();
  }

  Future<void> _reveal(Finder target) async {
    await _waitFor(target);

    if (target.evaluate().isEmpty) {
      await scrollUntilVisible(
        target,
        100,
        scrollable: find.byType(Scrollable).last,
      );
    }

    await ensureVisible(target);
    await pumpAndSettle();
  }

  Future<void> _waitFor(Finder target) async {
    for (var attempt = 0; attempt < 30; attempt++) {
      if (target.evaluate().isNotEmpty) {
        return;
      }

      await pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> fillUntilPassword() async {
    await fill('CPF', '529.982.247-25');
    await tapButton('Continuar');
    await fill('Nome', 'Maria');
    await fill('Sobrenome', 'Souza');
    await tapButton('Continuar');
    await fill('Telefone', '62999998888');
    await fill('E-mail', 'maria@example.com');
    await tapButton('Continuar');
    await fill('CEP', '74000000');
    await pumpAndSettle();
    await tapButton('Continuar');
    await fill('Senha', '482915');
    await fill('Confirmação', '482915');
  }
}
