import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

const brandGreen = [0x15, 0x6B, 0x44];
const rgbWithoutAlpha = 2;

class Png {
  Png(this.width, this.height, this.colorType, this.firstPixel);

  factory Png.read(String path) {
    final bytes = File(path).readAsBytesSync();
    final data = ByteData.sublistView(bytes);
    final image = BytesBuilder();
    var width = 0;
    var height = 0;
    var colorType = 0;

    for (var offset = 8; offset < bytes.length;) {
      final length = data.getUint32(offset);
      final type = ascii.decode(bytes.sublist(offset + 4, offset + 8));
      final start = offset + 8;

      if (type == 'IHDR') {
        width = data.getUint32(start);
        height = data.getUint32(start + 4);
        colorType = bytes[start + 9];
      } else if (type == 'IDAT') {
        image.add(bytes.sublist(start, start + length));
      }

      offset = start + length + 4;
    }

    final pixels = zlib.decode(image.toBytes());

    return Png(width, height, colorType, pixels.sublist(1, 4));
  }

  final int width;
  final int height;
  final int colorType;
  final List<int> firstPixel;
}

void expectBrandIcon(String path, int size) {
  final png = Png.read(path);

  expect([png.width, png.height], [size, size], reason: path);
  expect(png.colorType, rgbWithoutAlpha, reason: path);
  expect(png.firstPixel, brandGreen, reason: path);
}

void main() {
  test('the iOS icons use the brand green without transparency, in every '
      'size of the icon set (RNF05)', () {
    const folder = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final contents = jsonDecode(
      File('$folder/Contents.json').readAsStringSync(),
    ) as Map<String, dynamic>;

    for (final image in contents['images'] as List<dynamic>) {
      final entry = image as Map<String, dynamic>;
      final points = double.parse((entry['size'] as String).split('x').first);
      final scale = int.parse((entry['scale'] as String).replaceAll('x', ''));

      expectBrandIcon('$folder/${entry['filename']}', (points * scale).round());
    }
  });

  test('the Android icons use the brand green in every density (RNF05)', () {
    const sizes = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };

    sizes.forEach((density, size) {
      expectBrandIcon(
        'android/app/src/main/res/mipmap-$density/ic_launcher.png',
        size,
      );
    });
  });
}
