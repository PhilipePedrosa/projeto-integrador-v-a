abstract class Document {
  Document(String input) : value = input.replaceAll(RegExp(r'\D'), '');

  final String value;

  bool isValid();

  String formatted();
}
