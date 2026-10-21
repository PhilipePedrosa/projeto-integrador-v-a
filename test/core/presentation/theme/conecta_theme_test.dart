import 'package:conecta/core/presentation/theme/brand_colors.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Brand colors (RNF04)', () {
    test('brand green is #156B44', () {
      expect(BrandColors.green, const Color(0xFF156B44));
    });

    test('brand yellow is #FBB603', () {
      expect(BrandColors.yellow, const Color(0xFFFBB603));
    });

    test('dark theme accent green is #3CC37F', () {
      expect(BrandColors.darkAccentGreen, const Color(0xFF3CC37F));
    });
  });

  group('Light theme', () {
    final theme = ConectaTheme.light();

    test('uses brand green as the primary color', () {
      expect(theme.primaryColor, BrandColors.green);
    });

    test('uses a white background', () {
      expect(theme.scaffoldBackgroundColor, CupertinoColors.white);
    });

    test('has light brightness', () {
      expect(theme.brightness, Brightness.light);
    });
  });

  group('Dark theme', () {
    final theme = ConectaTheme.dark();

    test(
      'uses the lighter accent green as the primary color, for contrast',
      () {
        expect(theme.primaryColor, BrandColors.darkAccentGreen);
      },
    );

    test('uses a black background', () {
      expect(theme.scaffoldBackgroundColor, CupertinoColors.black);
    });

    test('uses black over the accent green, for contrast', () {
      expect(theme.primaryContrastingColor, CupertinoColors.black);
    });

    test('has dark brightness', () {
      expect(theme.brightness, Brightness.dark);
    });
  });
}
