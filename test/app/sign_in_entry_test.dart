import 'package:conecta/app/conecta_app.dart';
import 'package:conecta/app/customer_tab_bar.dart';
import 'package:conecta/app/routes.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/features/access/domain/sign_in_errors.dart';
import 'package:conecta/features/customer_account/presentation/sign_up_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../support/access_fakes.dart';
import '../support/app_dependencies.dart';
import '../support/sign_up_driver.dart';

void main() {
  Future<FakeAuthRepository> pumpEntry(
    WidgetTester tester, {
    Exception? failure,
  }) async {
    final repository = FakeAuthRepository(failure: failure);

    await tester.pumpWidget(
      withDependencies(
        fakeDependencies(authRepository: repository),
        const ConectaApp(initialRoute: Routes.signIn),
      ),
    );

    return repository;
  }

  Future<void> signIn(WidgetTester tester, String password) async {
    await tester.fill('CPF ou CNPJ', '529.982.247-25');
    await tester.fill('Senha', password);
    await tester.tapButton('Entrar');
  }

  testWidgets('HU01 criterion 1: a customer with an account signs in and the '
      'app opens the Saldo tab', (tester) async {
    await pumpEntry(tester);

    await signIn(tester, '482915');

    expect(find.byType(CustomerTabBar), findsOneWidget);
    expect(
      tester.widget<GlassTabBar>(find.byType(GlassTabBar)).selectedIndex,
      0,
    );
    expect(find.byType(ConectaBackButton), findsNothing);
  });

  testWidgets('HU01 criterion 2: a password without 6 digits shows the error '
      'in the field and is not sent', (tester) async {
    final repository = await pumpEntry(tester);

    await signIn(tester, '48a915');

    expect(find.text('A senha deve ter 6 números.'), findsOneWidget);
    expect(repository.attempts, isEmpty);
    expect(find.byType(CustomerTabBar), findsNothing);
  });

  testWidgets('HU01 criterion 3: after 5 wrong passwords, the app tells that '
      'the sign-in is locked and shows the time left', (tester) async {
    final lockEnd = DateTime.now().add(const Duration(minutes: 15));
    await pumpEntry(tester, failure: SignInLocked(lockEnd));

    await signIn(tester, '482915');

    expect(find.textContaining('Login bloqueado'), findsOneWidget);
    expect(find.textContaining('Tente de novo em 15 min.'), findsOneWidget);
    expect(find.byType(CustomerTabBar), findsNothing);
  });

  testWidgets('"Criar conta" opens the sign-up', (tester) async {
    await pumpEntry(tester);

    await tester.tapButton('Criar conta');

    expect(find.byType(SignUpPage), findsOneWidget);
  });
}
