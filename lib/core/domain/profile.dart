import 'package:conecta/core/domain/address.dart';
import 'package:conecta/core/domain/cpf.dart';
import 'package:conecta/core/domain/person_type.dart';

class Profile {
  const Profile({
    this.personType,
    this.name,
    this.lastName,
    this.legalName,
    this.tradeName,
    this.registrationStatus,
    this.cpf,
    this.phone,
    this.email,
    this.address,
  });

  final PersonType? personType;
  final String? name;
  final String? lastName;
  final String? legalName;
  final String? tradeName;
  final String? registrationStatus;
  final Cpf? cpf;
  final String? phone;
  final String? email;
  final Address? address;
}
