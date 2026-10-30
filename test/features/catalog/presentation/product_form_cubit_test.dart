import 'package:conecta/features/catalog/domain/manage_catalog.dart';
import 'package:conecta/features/catalog/domain/picked_image.dart';
import 'package:conecta/features/catalog/presentation/product_form_cubit.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/catalog_fakes.dart';

void main() {
  late FakeCatalogRepository repository;

  ProductFormCubit cubit({
    bool editing = false,
    PickedImage? picked,
    Exception? failure,
  }) {
    repository = FakeCatalogRepository()..failure = failure;

    return ProductFormCubit(
      manageCatalog: ManageCatalog(repository),
      imagePicker: FakeProductImagePicker(picked),
      product: editing ? product('Boné', '250', price: '30') : null,
    );
  }

  Future<ProductFormCubit> save({
    String name = 'Caneca',
    String price = '20',
    String points = '180,5',
    PickedImage? picked,
    Exception? failure,
  }) async {
    final form = cubit(picked: picked ?? pickedImage, failure: failure)
      ..enterName(name)
      ..enterPrice(price)
      ..enterPoints(points);

    await form.pickImage();
    await form.save();

    return form;
  }

  test('starts with the data of the product being changed', () {
    final form = cubit(editing: true);

    expect(form.state.name, 'Boné');
    expect(form.state.price, '30,00');
    expect(form.state.points, '250,00');
    expect(form.state.imageUrl, 'https://station.test/products/Boné.jpg');
    expect(form.state.editing, isTrue);
  });

  test('keeps the image chosen in the gallery', () async {
    final form = cubit(picked: pickedImage);

    await form.pickImage();

    expect(form.state.image, same(pickedImage));
  });

  test('keeps the previous image when the administrator gives up', () async {
    final form = cubit(editing: true);

    await form.pickImage();

    expect(form.state.image, isNull);
    expect(form.state.imageUrl, isNotNull);
  });

  test('saves the product with the image (RF21)', () async {
    final form = await save();
    final (draft, image) = repository.savedProducts.single;

    expect(draft.name, 'Caneca');
    expect(draft.price, Decimal.parse('20'));
    expect(draft.pointsCost, Decimal.parse('180.5'));
    expect(image, same(pickedImage));
    expect(form.state.done, isTrue);
  });

  test('shows the error of each field', () async {
    expect(
      (await save(name: ' ')).state.nameError,
      'Informe o nome do produto.',
    );
    expect(
      (await save(price: '0')).state.priceError,
      'Informe um preço maior que zero, com até duas casas.',
    );
    expect(
      (await save(points: '0')).state.pointsError,
      'Informe um custo em pontos maior que zero, com até duas casas.',
    );
    expect(
      (await save(points: 'x')).state.pointsError,
      'Informe um custo em pontos maior que zero, com até duas casas.',
    );

    final withoutImage = cubit()
      ..enterName('Caneca')
      ..enterPrice('20')
      ..enterPoints('180');

    await withoutImage.save();

    expect(withoutImage.state.imageError, 'Escolha a imagem do produto.');
    expect(repository.savedProducts, isEmpty);
  });

  test('warns when the product could not be saved', () async {
    final form = await save(failure: Exception('offline'));

    expect(form.state.errorMessage, 'Não foi possível salvar. Tente de novo.');
    expect(form.state.done, isFalse);
  });

  test('deletes the product being changed', () async {
    final form = cubit(editing: true);

    await form.delete();

    expect(repository.deletedProducts, ['id-Boné']);
    expect(form.state.done, isTrue);
  });

  test('warns when the product could not be deleted', () async {
    final form = cubit(editing: true, failure: Exception('offline'));

    await form.delete();

    expect(form.state.errorMessage, 'Não foi possível excluir. Tente de novo.');
  });
}
