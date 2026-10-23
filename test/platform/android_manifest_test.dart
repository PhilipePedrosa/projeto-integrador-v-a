import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the release build may use the network, for Supabase and ViaCEP', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(
      manifest,
      contains(
        '<uses-permission android:name="android.permission.INTERNET" />',
      ),
    );
  });
}
