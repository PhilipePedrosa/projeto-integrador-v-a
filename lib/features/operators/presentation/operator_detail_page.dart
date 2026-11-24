import 'package:conecta/core/presentation/components/bar_button.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/confirmation_dialog.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/components/initials_avatar.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/operators/domain/operator.dart';
import 'package:conecta/features/operators/presentation/operator_detail_cubit.dart';
import 'package:conecta/features/operators/presentation/operator_detail_state.dart';
import 'package:conecta/features/operators/presentation/role_label.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OperatorDetailPage extends StatelessWidget {
  const OperatorDetailPage({
    required this.onEdit,
    required this.onPasswordReset,
    super.key,
  });

  final ValueChanged<Operator> onEdit;
  final ValueChanged<String> onPasswordReset;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OperatorDetailCubit, OperatorDetailState>(
      listenWhen: (previous, current) =>
          current.temporaryPassword != null &&
          previous.temporaryPassword != current.temporaryPassword,
      listener: (context, state) => onPasswordReset(state.temporaryPassword!),
      builder: (context, state) {
        final operator = state.operator;

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: ConectaNavigationBar(
            title: 'Detalhe do operador',
            actions: [
              BarButton.text(
                'Editar',
                onPressed: state.isBusy ? null : () => onEdit(operator),
              ),
            ],
          ),
          child: SafeArea(
            child: ListView(
              children: [
                _Header(operator),
                CupertinoListSection.insetGrouped(
                  header: const Text('Acesso'),
                  children: [
                    _Row(label: 'Usuário', value: Text(operator.username)),
                    _Row(
                      label: 'Situação',
                      value: _SituationBadge(active: operator.active),
                    ),
                  ],
                ),
                CupertinoListSection.insetGrouped(
                  header: const Text('Perfil'),
                  children: [
                    _Row(label: 'CPF', value: Text(operator.cpf.formatted())),
                    _Row(
                      label: 'Cadastrado em',
                      value: Text(formatDate(operator.createdAt.toLocal())),
                    ),
                  ],
                ),
                if (state.errorMessage case final error?) ErrorMessage(error),
                _AccessAction(operator: operator, isBusy: state.isBusy),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.operator);

  final Operator operator;

  @override
  Widget build(BuildContext context) {
    final textTheme = CupertinoTheme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Row(
        children: [
          InitialsAvatar(operator.name, size: 56),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  operator.name,
                  style: textTheme.navTitleTextStyle.copyWith(fontSize: 20),
                ),
                Text(
                  roleLabel(operator.role),
                  style: TextStyle(
                    color: ConectaTheme.secondaryTextColor.resolveFrom(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) {
    return CupertinoListTile(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      title: Text(label),
      additionalInfo: DefaultTextStyle.merge(
        style: TextStyle(
          color: ConectaTheme.secondaryTextColor.resolveFrom(context),
        ),
        child: value,
      ),
    );
  }
}

class _SituationBadge extends StatelessWidget {
  const _SituationBadge({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active
        ? CupertinoTheme.of(context).primaryColor
        : ConectaTheme.errorColor.resolveFrom(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        active ? 'Ativo' : 'Inativo',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _AccessAction extends StatelessWidget {
  const _AccessAction({required this.operator, required this.isBusy});

  final Operator operator;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final active = operator.active;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        children: [
          CupertinoButton(
            minimumSize: const Size.square(48),
            onPressed: isBusy ? null : () => _confirmReset(context),
            child: const Text('Redefinir senha'),
          ),
          CupertinoButton(
            minimumSize: const Size.square(48),
            onPressed: isBusy ? null : () => _confirm(context, active: active),
            child: Text(
              active ? 'Inativar operador' : 'Reativar operador',
              style: active
                  ? TextStyle(
                      color: ConectaTheme.errorColor.resolveFrom(context),
                    )
                  : null,
            ),
          ),
          if (active)
            Text(
              'Um operador inativo não consegue entrar nem fazer resgates. '
              'O histórico dele é mantido.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: ConectaTheme.secondaryTextColor.resolveFrom(context),
              ),
            ),
        ],
      ),
    );
  }

  static Future<void> _confirmReset(BuildContext context) async {
    final cubit = context.read<OperatorDetailCubit>();
    final confirmed = await showConfirmation(
      context,
      title: 'Redefinir senha?',
      content:
          'A senha do operador volta a ser 123123, e ele precisa trocá-la no '
          'próximo login. As sessões abertas dele são encerradas.',
      cancelLabel: 'Cancelar',
      confirmLabel: 'Redefinir',
      destructive: true,
    );

    if (confirmed) {
      await cubit.resetPassword();
    }
  }

  static Future<void> _confirm(
    BuildContext context, {
    required bool active,
  }) async {
    final cubit = context.read<OperatorDetailCubit>();
    final confirmed = await showConfirmation(
      context,
      title: active ? 'Inativar operador?' : 'Reativar operador?',
      content: active
          ? 'O operador perde o acesso, e o aparelho dele deixa de ser '
                'validado.'
          : 'O operador volta a entrar no aplicativo.',
      cancelLabel: 'Cancelar',
      confirmLabel: active ? 'Inativar' : 'Reativar',
      destructive: active,
    );

    if (confirmed) {
      await cubit.setActive(active: !active);
    }
  }
}
