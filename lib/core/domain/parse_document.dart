import 'package:conecta/core/domain/cnpj.dart';
import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/document.dart';

Document parseDocument(String input) {
  final cnpj = Cnpj(input);

  return cnpj.value.length == Cnpj.length ? cnpj : Cpf(input);
}
