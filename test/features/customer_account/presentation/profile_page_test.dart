import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/access/domain/sign_out.dart';
import 'package:conecta/features/customer_account/presentation/profile_cubit.dart';
import 'package:conecta/features/customer_account/presentation/profile_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/access_fakes.dart';

void main() {
  late FakeAuthRepository repository;
  late int signedOut;

  Future<void> pumpPage(
    WidgetTester tester, {
    CupertinoThemeData? theme,
  }) async {
    repository = FakeAuthRepository();
    signedOut = 0;

    await tester.pumpWidget(
      CupertinoApp(
        theme: theme ?? ConectaTheme.light(),
        home: BlocProvider(
          create: (_) => ProfileCubit(
            signOut: SignOut(
              repository,
              FakeCredentialVault(events: repository.events),
              FakeLocalCache(repository.events),
            ),
          ),
          child: ProfilePage(onSignedOut: () => signedOut++),
        ),
      ),
    );
  }

  testWidgets('signs out from "Sair" and reports it (T18)', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.widgetWithText(CupertinoButton, 'Sair'));
    await tester.pumpAndSettle();

    expect(repository.events, ['sign out', 'delete credential', 'clear cache']);
    expect(signedOut, 1);
  });

  for (final (name, theme) in [
    ('light', ConectaTheme.light()),
    ('dark', ConectaTheme.dark()),
  ]) {
    testWidgets('in the $name theme, the page meets the contrast and tap '
        'target guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(tester, theme: theme);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      semantics.dispose();
    });
  }
}
