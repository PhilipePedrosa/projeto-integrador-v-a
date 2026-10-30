import 'package:conecta/core/domain/product.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/features/catalog/domain/catalog_errors.dart';
import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/domain/product_draft.dart';
import 'package:conecta/features/catalog/domain/product_image_picker.dart';
import 'package:conecta/features/catalog/presentation/product_form_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProductFormCubit extends Cubit<ProductFormState> {
  ProductFormCubit({
    required this._manageCatalog,
    required this._imagePicker,
    Product? product,
  }) : _id = product?.id,
       super(
         ProductFormState(
           editing: product != null,
           name: product?.name ?? '',
           price: product == null ? '' : formatDecimal(product.price),
           points: product == null ? '' : formatDecimal(product.pointsCost),
           imageUrl: product?.imageUrl,
         ),
       );

  static const missingName = 'Informe o nome do produto.';
  static const missingImage = 'Escolha a imagem do produto.';
  static const invalidPrice =
      'Informe um preço maior que zero, com até duas casas.';
  static const invalidPoints =
      'Informe um custo em pontos maior que zero, com até duas casas.';
  static const saveFailed = 'Não foi possível salvar. Tente de novo.';
  static const deleteFailed = 'Não foi possível excluir. Tente de novo.';

  final ManageCatalog _manageCatalog;
  final ProductImagePicker _imagePicker;
  final String? _id;

  void enterName(String name) => emit(state.copyWith(name: name));

  void enterPrice(String price) => emit(state.copyWith(price: price));

  void enterPoints(String points) => emit(state.copyWith(points: points));

  Future<void> pickImage() async {
    final image = await _imagePicker.pick();

    emit(state.copyWith(image: image));
  }

  Future<void> save() async {
    final price = parseDecimal(state.price);
    final points = parseDecimal(state.points);

    if (price == null || points == null) {
      emit(
        state.copyWith(
          priceError: price == null ? invalidPrice : null,
          pointsError: points == null ? invalidPoints : null,
        ),
      );

      return;
    }

    emit(state.copyWith(isBusy: true));

    try {
      await _manageCatalog.saveProduct(
        ProductDraft(
          id: _id,
          name: state.name,
          price: price,
          pointsCost: points,
        ),
        state.image,
      );
      emit(state.copyWith(isBusy: false, done: true));
    } on InvalidProductField catch (invalid) {
      emit(_fieldError(invalid.field));
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: saveFailed));
    }
  }

  Future<void> delete() async {
    emit(state.copyWith(isBusy: true));

    try {
      await _manageCatalog.deleteProduct(_id!);
      emit(state.copyWith(isBusy: false, done: true));
    } on Exception {
      emit(state.copyWith(isBusy: false, errorMessage: deleteFailed));
    }
  }

  ProductFormState _fieldError(ProductField field) {
    return switch (field) {
      ProductField.name => state.copyWith(
        isBusy: false,
        nameError: missingName,
      ),
      ProductField.image => state.copyWith(
        isBusy: false,
        imageError: missingImage,
      ),
      ProductField.price => state.copyWith(
        isBusy: false,
        priceError: invalidPrice,
      ),
      ProductField.pointsCost => state.copyWith(
        isBusy: false,
        pointsError: invalidPoints,
      ),
    };
  }
}
