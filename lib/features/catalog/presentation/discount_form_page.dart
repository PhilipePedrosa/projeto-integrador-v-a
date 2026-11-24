import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/confirmation_dialog.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/presentation/discount_form_cubit.dart';
import 'package:conecta/features/catalog/presentation/discount_form_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DiscountFormPage extends StatelessWidget {
  const DiscountFormPage({required this.onDone, super.key});

  final VoidCallback onDone;

  static const _decimalKeyboard = TextInputType.numberWithOptions(
    decimal: true,
  );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DiscountFormCubit, DiscountFormState>(
      listenWhen: (previous, current) => !previous.done && current.done,
      listener: (context, state) => onDone(),
      builder: (context, state) {
        final cubit = context.read<DiscountFormCubit>();

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: ConectaNavigationBar(
            title: state.editing ? 'Desconto' : 'Novo desconto',
          ),
          child: SafeArea(
            child: ListView(
              children: [
                CupertinoFormSection.insetGrouped(
                  children: [
                    _Field(
                      label: 'Valor',
                      initialValue: state.amount,
                      keyboardType: _decimalKeyboard,
                      onChanged: cubit.enterAmount,
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: CupertinoListTile(
                        title: const Text('Combustível'),
                        additionalInfo: Text(state.fuelName ?? 'Escolher'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => _chooseFuel(context, state, cubit),
                      ),
                    ),
                    _Field(
                      label: 'Litragem do marco',
                      initialValue: state.milestone,
                      keyboardType: _decimalKeyboard,
                      onChanged: cubit.enterMilestone,
                    ),
                    _Field(
                      label: 'Validade em dias',
                      initialValue: state.validity,
                      keyboardType: TextInputType.number,
                      onChanged: cubit.enterValidity,
                    ),
                    MergeSemantics(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: CupertinoListTile(
                          title: const Text('Não acumula'),
                          trailing: CupertinoSwitch(
                            value: state.nonCumulative,
                            onChanged: (value) =>
                                cubit.setNonCumulative(nonCumulative: value),
                          ),
                          onTap: () => cubit.setNonCumulative(
                            nonCumulative: !state.nonCumulative,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                for (final error in [
                  ?state.amountError,
                  ?state.fuelError,
                  ?state.milestoneError,
                  ?state.validityError,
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
                      'Excluir desconto',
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

  static Future<void> _chooseFuel(
    BuildContext context,
    DiscountFormState state,
    DiscountFormCubit cubit,
  ) {
    return showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => CupertinoActionSheet(
        title: const Text('Combustível'),
        actions: [
          for (final fuel in state.fuels)
            CupertinoActionSheetAction(
              onPressed: () {
                cubit.chooseFuel(fuel.id);
                Navigator.of(sheetContext).pop();
              },
              child: Text(fuel.name),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(sheetContext).pop(),
          child: const Text('Cancelar'),
        ),
      ),
    );
  }

  static Future<void> _confirmDeletion(
    BuildContext context,
    DiscountFormCubit cubit,
  ) async {
    final confirmed = await showConfirmation(
      context,
      title: 'Excluir desconto?',
      content:
          'O desconto deixa de ser concedido. Os descontos já conquistados '
          'continuam valendo até vencer.',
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
    required this.keyboardType,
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
