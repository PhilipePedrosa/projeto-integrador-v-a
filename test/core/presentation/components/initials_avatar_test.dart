import 'package:conecta/core/presentation/components/initials_avatar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<Text> pumpAvatar(
    WidgetTester tester,
    String name, {
    double size = 40,
  }) async {
    await tester.pumpWidget(
      CupertinoApp(
        theme: ConectaTheme.light(),
        home: Center(child: InitialsAvatar(name, size: size)),
      ),
    );

    return tester.widget<Text>(find.byType(Text));
  }

  testWidgets('shows the initials of the first and the last name in an '
      'avatar of 40 points', (tester) async {
    await tester.pumpWidget(
      CupertinoApp(
        theme: ConectaTheme.light(),
        home: const Center(child: InitialsAvatar(' maria  da silva souza ')),
      ),
    );

    expect(find.text('MS'), findsOneWidget);
    expect(tester.getSize(find.byType(InitialsAvatar)), const Size(40, 40));
  });

  testWidgets('shows one initial for a single name', (tester) async {
    final initials = await pumpAvatar(tester, 'ana');

    expect(initials.data, 'A');
  });

  testWidgets('keeps the initials at 40% of the size of the avatar', (
    tester,
  ) async {
    final initials = await pumpAvatar(tester, 'Ana Lima', size: 56);

    expect(tester.getSize(find.byType(InitialsAvatar)), const Size(56, 56));
    expect(initials.style!.fontSize, closeTo(22.4, 0.001));
  });
}
