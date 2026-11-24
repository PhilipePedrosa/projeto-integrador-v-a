import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/confirmation_dialog.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/components/product_image.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/catalog/presentation/product_form_cubit.dart';
import 'package:conecta/features/catalog/presentation/product_form_state.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProductFormPage extends StatelessWidget {
  const ProductFormPage({required this.onDone, super.key});

  final VoidCallback onDone;

  static const _decimalKeyboard = TextInputType.numberWithOptions(
    decimal: true,
  );

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProductFormCubit, ProductFormState>(
      listenWhen: (previous, current) => !previous.done && current.done,
      listener: (context, state) => onDone(),
      builder: (context, state) {
        final cubit = context.read<ProductFormCubit>();

        return CupertinoPageScaffold(
          backgroundColor: CupertinoColors.systemGroupedBackground,
          navigationBar: ConectaNavigationBar(
            title: state.editing ? 'Produto' : 'Novo produto',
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
                _ImageSection(state: state, onPick: cubit.pickImage),
                if (state.imageError case final error?) ErrorMessage(error),
                CupertinoFormSection.insetGrouped(
                  children: [
                    _Field(
                      label: 'Preço',
                      initialValue: state.price,
                      keyboardType: _decimalKeyboard,
                      onChanged: cubit.enterPrice,
                    ),
                    _Field(
                      label: 'Custo em pontos',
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
                      'Excluir produto',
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
    ProductFormCubit cubit,
  ) async {
    final confirmed = await showConfirmation(
      context,
      title: 'Excluir produto?',
      content:
          'O produto sai da loja. Os resgates antigos continuam com o nome '
          'dele.',
      cancelLabel: 'Cancelar',
      confirmLabel: 'Excluir',
      destructive: true,
    );

    if (confirmed) {
      await cubit.delete();
    }
  }
}

class _ImageSection extends StatelessWidget {
  const _ImageSection({required this.state, required this.onPick});

  final ProductFormState state;
  final VoidCallback onPick;

  static const _size = 120.0;

  @override
  Widget build(BuildContext context) {
    final preview = switch ((state.image, state.imageUrl)) {
      (final image?, _) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          image.bytes,
          width: _size,
          height: _size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              const SizedBox.square(dimension: _size),
        ),
      ),
      (null, final url?) => ProductImage(url, size: _size),
      _ => null,
    };

    return CupertinoFormSection.insetGrouped(
      children: [
        CupertinoFormRow(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              ?preview,
              CupertinoButton(
                minimumSize: const Size.square(48),
                onPressed: onPick,
                child: const Text('Escolher imagem'),
              ),
            ],
          ),
        ),
      ],
    );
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
