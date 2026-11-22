import 'package:conecta/core/domain/address.dart';

class ProfileChanges {
  const ProfileChanges({
    required this.phone,
    required this.email,
    required this.address,
    this.name,
    this.lastName,
  });

  final String? name;
  final String? lastName;
  final String phone;
  final String email;
  final Address address;
}
