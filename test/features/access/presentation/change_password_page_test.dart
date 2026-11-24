import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/change_temporary_password.dart';
import 'package:conecta/features/access/presentation/change_password_cubit.dart';
import 'package:conecta/features/access/presentation/change_password_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';
import '../../../support/sign_up_driver.dart';

void main() {
  late List<Session> changed;

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
  }) async {
    changed = [];

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => ChangePasswordCubit(
            changePassword: ChangeTemporaryPassword(
              FakeAuthRepository(role: Role.attendant),
            ),
          ),
          child: ChangePasswordPage(onChanged: changed.add),
        ),
      ),
    );
  }

  Future<void> save(
    WidgetTester tester, {
    String newPassword = '482915',
    String confirmation = '482915',
  }) async {
    await tester.fill('Nova senha', newPassword);
    await tester.fill('Confirmação', confirmation);
    await tester.tapButton('Salvar');
  }

  EditableText field(WidgetTester tester, String label) {
    return tester.widget<EditableText>(
      find.descendant(
        of: find.widgetWithText(CupertinoTextFormFieldRow, label),
        matching: find.byType(EditableText),
      ),
    );
  }

  testWidgets('shows the new password and the confirmation in separate '
      'groups, without the way back (T05)', (tester) async {
    await pumpPage(tester);

    for (final label in ['Nova senha', 'Confirmação']) {
      expect(
        find.ancestor(
          of: find.widgetWithText(CupertinoTextFormFieldRow, label),
          matching: find.byType(CupertinoFormSection),
        ),
        findsOneWidget,
      );
      expect(field(tester, label).keyboardType, TextInputType.number);
      expect(field(tester, label).obscureText, isTrue);
    }

    expect(find.byType(CupertinoFormSection), findsNWidgets(2));
    expect(find.byType(ConectaBackButton), findsNothing);
  });

  testWidgets('reports the new session', (tester) async {
    await pumpPage(tester);

    await save(tester);

    expect(changed.single.role, Role.attendant);
  });

  testWidgets('shows each error below its own field', (tester) async {
    await pumpPage(tester);

    await save(tester, confirmation: '482916');

    final message = find.text('As senhas não conferem.');

    expect(message, findsOneWidget);
    expect(
      tester.getTopLeft(message).dy,
      greaterThan(
        tester
            .getBottomLeft(
              find.widgetWithText(CupertinoTextFormFieldRow, 'Confirmação'),
            )
            .dy,
      ),
    );
    expect(changed, isEmpty);
  });

  testWidgets('shows the refusal of 123123 below the new password', (
    tester,
  ) async {
    await pumpPage(tester);

    await save(tester, newPassword: '123123', confirmation: '123123');

    final message = find.text('A nova senha não pode ser 123123.');

    expect(
      tester.getTopLeft(message).dy,
      lessThan(
        tester
            .getTopLeft(
              find.widgetWithText(CupertinoTextFormFieldRow, 'Confirmação'),
            )
            .dy,
      ),
    );
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, theme: theme);

      await save(tester, newPassword: '123123', confirmation: '1');

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
