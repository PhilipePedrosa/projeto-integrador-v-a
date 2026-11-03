import 'package:conecta/features/catalog/domain/picked_image.dart';
import 'package:conecta/features/catalog/domain/product_image_picker.dart';
import 'package:image_picker/image_picker.dart';

class ImagePickerProductImagePicker implements ProductImagePicker {
  const ImagePickerProductImagePicker(this._picker);

  static const _maxWidth = 1024.0;
  static const _quality = 85;

  final ImagePicker _picker;

  @override
  Future<PickedImage?> pick() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: _maxWidth,
      imageQuality: _quality,
    );

    if (file == null) {
      return null;
    }

    final name = file.name.toLowerCase();
    final dot = name.lastIndexOf('.');

    return PickedImage(
      bytes: await file.readAsBytes(),
      extension: dot < 0 ? 'jpg' : name.substring(dot + 1),
    );
  }
}
