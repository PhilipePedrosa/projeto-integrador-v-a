import 'package:conecta/core/domain/document.dart';

class Cnpj extends Document {
  Cnpj(String input)
    : super(input.toUpperCase().replaceAll(RegExp('[^0-9A-Z]'), ''));

  static const length = 14;
  static final _format = RegExp(r'^[0-9A-Z]{12}\d{2}$');
  static const _firstWeights = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
  static const _secondWeights = [6, ..._firstWeights];
  static const _zero = 48;

  @override
  bool isValid() {
    if (!_format.hasMatch(value) || value.split('').toSet().length == 1) {
      return false;
    }

    final values = value.codeUnits.map((unit) => unit - _zero).toList();

    return _checkDigit(values, _firstWeights) == values[12] &&
        _checkDigit(values, _secondWeights) == values[13];
  }

  @override
  String formatted() {
    return '${value.substring(0, 2)}.${value.substring(2, 5)}.'
        '${value.substring(5, 8)}/${value.substring(8, 12)}-'
        '${value.substring(12)}';
  }

  static int _checkDigit(List<int> values, List<int> weights) {
    var sum = 0;

    for (var index = 0; index < weights.length; index++) {
      sum += values[index] * weights[index];
    }

    final remainder = sum % 11;

    return remainder < 2 ? 0 : 11 - remainder;
  }
}
