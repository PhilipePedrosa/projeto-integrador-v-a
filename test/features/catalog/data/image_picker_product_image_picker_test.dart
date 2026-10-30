import 'dart:typed_data';

import 'package:conecta/features/catalog/data/image_picker_product_image_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

class MockImagePicker extends Mock implements ImagePicker {}

void main() {
  late MockImagePicker picker;

  setUp(() {
    picker = MockImagePicker();
    registerFallbackValue(ImageSource.gallery);
  });

  void pickReturns(XFile? file) {
    when(
      () => picker.pickImage(
        source: any(named: 'source'),
        maxWidth: any(named: 'maxWidth'),
        imageQuality: any(named: 'imageQuality'),
      ),
    ).thenAnswer((_) async => file);
  }

  test('picks a reduced image from the gallery', () async {
    pickReturns(
      XFile.fromData(Uint8List.fromList([7, 8]), path: '/tmp/Foto.PNG'),
    );

    final image = await ImagePickerProductImagePicker(picker).pick();

    expect(image?.bytes, [7, 8]);
    expect(image?.extension, 'png');
    verify(
      () => picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 85,
      ),
    ).called(1);
  });

  test('uses jpg when the file has no extension', () async {
    pickReturns(XFile.fromData(Uint8List(1), path: '/tmp/foto'));

    expect(
      (await ImagePickerProductImagePicker(picker).pick())?.extension,
      'jpg',
    );
  });

  test('has no image when the administrator gives up', () async {
    pickReturns(null);

    expect(await ImagePickerProductImagePicker(picker).pick(), isNull);
  });
}
