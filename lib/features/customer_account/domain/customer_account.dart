import 'package:conecta/core/domain/document.dart';
import 'package:conecta/core/domain/person_type.dart';
import 'package:conecta/core/domain/profile.dart';

class CustomerAccount {
  const CustomerAccount({
    required this.document,
    required this.customerSince,
    required this.profile,
  });

  final Document document;
  final DateTime customerSince;
  final Profile profile;

  bool get isCompany => profile.personType == PersonType.company;

  String get displayName {
    if (!isCompany) {
      return '${profile.name} ${profile.lastName}';
    }

    final tradeName = profile.tradeName?.trim() ?? '';

    return tradeName.isEmpty ? profile.legalName! : tradeName;
  }
}
