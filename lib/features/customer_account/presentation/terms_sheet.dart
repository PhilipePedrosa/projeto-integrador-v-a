import 'package:conecta/features/customer_account/presentation/terms.dart';
import 'package:flutter/cupertino.dart';

Future<void> showTermsSheet(BuildContext context) {
  return showCupertinoSheet<void>(
    context: context,
    scrollableBuilder: (context, controller) => CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Termos'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ),
      child: SafeArea(
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Termos de uso e política de privacidade',
              style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
            ),
            const Text('Versão $termsVersion'),
            for (final section in termsSections) ...[
              const SizedBox(height: 16),
              Text(
                section.title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(section.body),
            ],
          ],
        ),
      ),
    ),
  );
}
