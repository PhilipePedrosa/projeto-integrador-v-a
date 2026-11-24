import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/confirmation_dialog.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/presentation/fuel_form_cubit.dart';
import 'package:conecta/features/catalog/presentation/fuel_form_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FuelFormPage extends StatelessWidget {
  const FuelFormPage({required this.onDone, super.key});

  final VoidCallback onDone;

  static const _decimalKeyboard = TextInputType.numberWithOptions(
    decimal: true,
  );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FuelFormCubit, FuelFormState>(
      listenWhen: (previous, current) => !previous.done && current.done,
      listener: (context, state) => onDone(),
      builder: (context, state) {
        final cubit = context.read<FuelFormCubit>();

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: ConectaNavigationBar(
            title: state.editing ? 'Combustível' : 'Novo combustível',
          ),
          child: SafeArea(
            child: ListView(
              children: [
                CupertinoFormSection.insetGrouped(
                  children: [
                    _Field(
                      label: 'Nome',
                      initialValue: state.name,
                      onChanged: cubit.enterName,
                    ),
                  ],
                ),
                if (state.nameError case final error?) ErrorMessage(error),
                CupertinoFormSection.insetGrouped(
                  children: [
                    _Field(
                      label: 'Preço por litro',
                      initialValue: state.price,
                      keyboardType: _decimalKeyboard,
                      onChanged: cubit.enterPrice,
                    ),
                    _Field(
                      label: 'Pontos por litro',
                      initialValue: state.points,
                      keyboardType: _decimalKeyboard,
                      onChanged: cubit.enterPoints,
                    ),
                  ],
                ),
                for (final error in [
                  ?state.priceError,
                  ?state.pointsError,
                  ?state.errorMessage,
                ])
                  ErrorMessage(error),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: CupertinoButton.filled(
                    onPressed: state.isBusy ? null : cubit.save,
                    child: const Text('Salvar'),
                  ),
                ),
                if (state.editing)
                  CupertinoButton(
                    minimumSize: const Size.square(48),
                    onPressed: state.isBusy
                        ? null
                        : () => _confirmDeletion(context, cubit),
                    child: Text(
                      'Excluir combustível',
                      style: TextStyle(
                        color: ConectaTheme.errorColor.resolveFrom(context),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<void> _confirmDeletion(
    BuildContext context,
    FuelFormCubit cubit,
  ) async {
    final confirmed = await showConfirmation(
      context,
      title: 'Excluir combustível?',
      content:
          'O combustível sai do totem. Os pontos já creditados continuam '
          'os mesmos.',
      cancelLabel: 'Cancelar',
      confirmLabel: 'Excluir',
      destructive: true,
    );

    if (confirmed) {
      await cubit.delete();
    }
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.keyboardType = TextInputType.text,
  });

  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final TextInputType keyboardType;

  @override
  Widget build(BuildContext context) {
    return CupertinoTextFormFieldRow(
      prefix: Text(label),
      initialValue: initialValue,
      keyboardType: keyboardType,
      textAlign: TextAlign.end,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      onChanged: onChanged,
    );
  }
}
