import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/components/initials_avatar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/operator_names.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/presentation/choose_operator_cubit.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SelectOperatorPage extends StatelessWidget {
  const SelectOperatorPage({
    required this.onChosen,
    required this.onCancel,
    super.key,
  });

  final ValueChanged<RedemptionOperator> onChosen;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChooseOperatorCubit, ChooseOperatorState>(
      listenWhen: (previous, current) =>
          previous.chosen == null && current.chosen != null,
      listener: (context, state) => onChosen(state.chosen!),
      builder: (context, state) => CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          automaticallyImplyLeading: false,
          leading: CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size.square(48),
            onPressed: onCancel,
            child: const Text('Cancelar'),
          ),
          middle: const Text('Resgatar pontos'),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Quem é você?',
                style: CupertinoTheme.of(context)
                    .textTheme
                    .navLargeTitleTextStyle
                    .copyWith(fontSize: 28),
              ),
              const SizedBox(height: 16),
              if (state.operators case final operators?)
                _OperatorGrid(operators: operators, selected: state.selected),
              if (state.selected case final selected?)
                _PasswordField(
                  key: ValueKey(selected.id),
                  operator: selected,
                  state: state,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OperatorGrid extends StatelessWidget {
  const _OperatorGrid({required this.operators, required this.selected});

  static const _selectedBackground = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE3F1E8),
    darkColor: Color(0xFF1C3326),
  );

  final List<RedemptionOperator> operators;
  final RedemptionOperator? selected;

  @override
  Widget build(BuildContext context) {
    final labels = operatorLabels(operators);
    final primary = CupertinoTheme.of(context).primaryColor;

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.15,
      children: [
        for (final operator in operators)
          Semantics(
            button: true,
            selected: operator.id == selected?.id,
            child: GestureDetector(
              onTap: () => context.read<ChooseOperatorCubit>().select(operator),
              child: Container(
                decoration: BoxDecoration(
                  color: operator.id == selected?.id
                      ? _selectedBackground.resolveFrom(context)
                      : CupertinoColors.secondarySystemGroupedBackground
                            .resolveFrom(context),
                  border: Border.all(
                    color: operator.id == selected?.id
                        ? primary
                        : const Color(0x00000000),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    InitialsAvatar(operator.name),
                    const SizedBox(height: 8),
                    Text(
                      labels[operator.id]!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.operator,
    required this.state,
    super.key,
  });

  final RedemptionOperator operator;
  final ChooseOperatorState state;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Senha de ${operator.name}',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: ConectaTheme.secondaryTextColor.resolveFrom(context),
            ),
          ),
          const SizedBox(height: 8),
          _ClearingField(
            password: state.password,
            enabled: !state.isBusy,
            onChanged: context.read<ChooseOperatorCubit>().enterPassword,
          ),
          if (state.errorMessage case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ErrorMessage(error),
            ),
        ],
      ),
    );
  }
}

class _ClearingField extends StatefulWidget {
  const _ClearingField({
    required this.password,
    required this.enabled,
    required this.onChanged,
  });

  final String password;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  State<_ClearingField> createState() => _ClearingFieldState();
}

class _ClearingFieldState extends State<_ClearingField> {
  late final _controller = TextEditingController(text: widget.password);

  @override
  void didUpdateWidget(_ClearingField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.password != _controller.text) {
      _controller.text = widget.password;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoTextField(
      controller: _controller,
      enabled: widget.enabled,
      autofocus: true,
      obscureText: true,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      maxLength: 6,
      padding: const EdgeInsets.all(14),
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(fontSize: 24, letterSpacing: 12),
      onChanged: widget.onChanged,
    );
  }
}
