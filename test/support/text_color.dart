import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

int? textColorOf(WidgetTester tester, String text) {
  return tester.widget<Text>(find.text(text)).style?.color?.toARGB32();
}
