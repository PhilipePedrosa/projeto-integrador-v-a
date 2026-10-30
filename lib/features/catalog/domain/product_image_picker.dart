import 'package:conecta/features/catalog/domain/picked_image.dart';

abstract interface class ProductImagePicker {
  Future<PickedImage?> pick();
}
