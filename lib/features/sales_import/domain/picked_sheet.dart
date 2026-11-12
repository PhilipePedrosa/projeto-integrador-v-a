import 'dart:typed_data';

class PickedSheet {
  const PickedSheet({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}
