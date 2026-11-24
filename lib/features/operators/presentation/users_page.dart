import 'package:conecta/core/presentation/components/bar_button.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/components/initials_avatar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/presentation/role_label.dart';
import 'package:conecta/features/operators/presentation/users_cubit.dart';
import 'package:conecta/features/operators/presentation/users_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UsersPage extends StatelessWidget {
  const UsersPage({required this.onAdd, required this.onOpen, super.key});

  final VoidCallback onAdd;
  final ValueChanged<Operator> onOpen;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CupertinoColors.systemGroupedBackground,
      navigationBar: ConectaNavigationBar(
        title: 'Usuários',
        actions: [
          BarButton.icon(
            CupertinoIcons.add,
            label: 'Adicionar operador',
            onPressed: onAdd,
          ),
        ],
      ),
      child: SafeArea(
        child: BlocBuilder<UsersCubit, UsersState>(
          builder: (context, state) => ListView(
            children: [
              _SituationFilter(active: state.active),
              if (state.errorMessage case final error?) ErrorMessage(error),
              if (state.operators case final operators?)
                _OperatorList(
                  operators: operators,
                  active: state.active,
                  onOpen: onOpen,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SituationFilter extends StatelessWidget {
  const _SituationFilter({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: CupertinoSlidingSegmentedControl<bool>(
        groupValue: active,
        onValueChanged: (value) =>
            context.read<UsersCubit>().chooseSituation(active: value!),
        children: const {true: _Segment('Ativos'), false: _Segment('Inativos')},
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: 48, child: Center(child: Text(label)));
  }
}

class _OperatorList extends StatelessWidget {
  const _OperatorList({
    required this.operators,
    required this.active,
    required this.onOpen,
  });

  final List<Operator> operators;
  final bool active;
  final ValueChanged<Operator> onOpen;

  @override
  Widget build(BuildContext context) {
    if (operators.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          active ? 'Nenhum operador ativo.' : 'Nenhum operador inativo.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: ConectaTheme.secondaryTextColor.resolveFrom(context),
          ),
        ),
      );
    }

    return CupertinoListSection.insetGrouped(
      children: [
        for (final operator in operators)
          CupertinoListTile(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            leading: InitialsAvatar(operator.name),
            leadingSize: 40,
            title: Text(operator.name),
            subtitle: Text(
              operator.temporaryPassword
                  ? 'Senha temporária ainda não trocada'
                  : operator.username,
            ),
            additionalInfo: Text(roleLabel(operator.role)),
            trailing: const CupertinoListTileChevron(),
            onTap: () => onOpen(operator),
          ),
      ],
    );
  }
}
