abstract class Document {
  const Document(this.value);

  final String value;

  bool isValid();

  String formatted();
}
