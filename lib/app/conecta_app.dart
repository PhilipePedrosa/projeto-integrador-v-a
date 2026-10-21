import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';

class ConectaApp extends StatelessWidget {
  const ConectaApp({required this.home, super.key});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      title: 'Conecta',
      debugShowCheckedModeBanner: false,
      builder: (context, child) => CupertinoTheme(
        data: ConectaTheme.forBrightness(
          MediaQuery.platformBrightnessOf(context),
        ),
        child: child!,
      ),
      home: home,
    );
  }
}
