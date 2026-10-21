import 'package:conecta/core/domain/address.dart';

abstract interface class PostalCodeLookup {
  Future<Address> lookUp(String postalCode);
}
