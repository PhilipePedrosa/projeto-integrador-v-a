class Password {
  const Password._(this.value);

  static const temporaryValue = '123123';
  static final _format = RegExp(r'^\d{6}$');

  final String value;

  static Password create(String value) {
    if (!_format.hasMatch(value)) {
      throw const FormatException('The password must have exactly 6 digits.');
    }

    return Password._(value);
  }

  bool isTemporary() => value == temporaryValue;
}
