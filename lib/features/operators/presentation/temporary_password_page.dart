import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:flutter/cupertino.dart';

class TemporaryPasswordPage extends StatelessWidget {
  const TemporaryPasswordPage({
    required this.password,
    required this.onDone,
    this.instruction = afterRegistration,
    super.key,
  });

  static const afterRegistration =
      'Repasse esta senha ao novo operador. Ele vai trocá-la no primeiro '
      'login.';
  static const afterReset =
      'Repasse esta senha ao operador. Ele vai trocá-la no próximo login.';

  final String password;
  final String instruction;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final textTheme = CupertinoTheme.of(context).textTheme;

    return CupertinoPageScaffold(
      navigationBar: const ConectaNavigationBar(
        automaticallyImplyLeading: false,
        title: 'Senha temporária',
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text(password, style: textTheme.navLargeTitleTextStyle),
              const SizedBox(height: 16),
              Text(instruction, textAlign: TextAlign.center),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: CupertinoButton.filled(
                  onPressed: onDone,
                  child: const Text('Concluir'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
