import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

extension SignUpDriver on WidgetTester {
  Future<void> fill(String label, String text) async {
    await enterText(
      find.descendant(
        of: find.widgetWithText(CupertinoTextFormFieldRow, label),
        matching: find.byType(EditableText),
      ),
      text,
    );
    await pump();
  }

  Future<void> tapButton(String label) async {
    await tap(find.widgetWithText(CupertinoButton, label));
    await pumpAndSettle();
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
