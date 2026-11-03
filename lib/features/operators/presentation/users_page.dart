import 'package:flutter/cupertino.dart';

class UsersPage extends StatelessWidget {
  const UsersPage({required this.onAdd, super.key});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Usuários'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(48),
          onPressed: onAdd,
          child: const Icon(
            CupertinoIcons.add,
            semanticLabel: 'Adicionar operador',
          ),
        ),
      ),
      child: const SizedBox.expand(),
    );
  }
}
