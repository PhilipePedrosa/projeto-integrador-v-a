import 'package:conecta/core/domain/document.dart';

class Cpf extends Document {
  Cpf(String input) : super(input.replaceAll(RegExp(r'\D'), ''));

  static const _length = 11;

  @override
  bool isValid() {
    if (value.length != _length || value.split('').toSet().length == 1) {
      return false;
    }

    final digits = value.split('').map(int.parse).toList();

    return _checkDigit(digits, 9) == digits[9] &&
        _checkDigit(digits, 10) == digits[10];
  }

  @override
  String formatted() {
    return '${value.substring(0, 3)}.${value.substring(3, 6)}.'
        '${value.substring(6, 9)}-${value.substring(9)}';
  }

  static int _checkDigit(List<int> digits, int position) {
    var sum = 0;

    for (var index = 0; index < position; index++) {
      sum += digits[index] * (position + 1 - index);
    }

    final remainder = sum * 10 % 11;

    return remainder == 10 ? 0 : remainder;
  }
}
