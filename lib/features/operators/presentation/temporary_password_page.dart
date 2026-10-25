import 'package:flutter/cupertino.dart';

class TemporaryPasswordPage extends StatelessWidget {
  const TemporaryPasswordPage({
    required this.password,
    required this.onDone,
    super.key,
  });

  final String password;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final textTheme = CupertinoTheme.of(context).textTheme;

    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        automaticallyImplyLeading: false,
        middle: Text('Senha temporária'),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Text(password, style: textTheme.navLargeTitleTextStyle),
              const SizedBox(height: 16),
              const Text(
                'Repasse esta senha ao novo operador. Ele vai trocá-la no '
                'primeiro login.',
                textAlign: TextAlign.center,
              ),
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
