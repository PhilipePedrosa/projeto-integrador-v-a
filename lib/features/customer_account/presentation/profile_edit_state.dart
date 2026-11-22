import 'package:conecta/core/domain/address.dart';
import 'package:conecta/features/customer_account/domain/profile_repository.dart';
import 'package:flutter/foundation.dart';

@immutable
class ProfileEditFields {
  const ProfileEditFields({
    required this.name,
    required this.lastName,
    required this.phone,
    required this.email,
    required this.postalCode,
    required this.address,
  });

  final String name;
  final String lastName;
  final String phone;
  final String email;
  final String postalCode;
  final Address? address;

  ProfileEditFields copyWith({
    String? name,
    String? lastName,
    String? phone,
    String? email,
    String? postalCode,
    ValueGetter<Address?>? address,
  }) {
    return ProfileEditFields(
      name: name ?? this.name,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      postalCode: postalCode ?? this.postalCode,
      address: address == null ? this.address : address(),
    );
  }
}

@immutable
class ProfileEditState {
  const ProfileEditState({
    required this.fields,
    this.isBusy = false,
    this.errorMessage,
    this.outcome,
  });

  final ProfileEditFields fields;
  final bool isBusy;
  final String? errorMessage;
  final SaveOutcome? outcome;

  ProfileEditState copyWith({
    ProfileEditFields? fields,
    bool? isBusy,
    String? errorMessage,
    SaveOutcome? outcome,
  }) {
    return ProfileEditState(
      fields: fields ?? this.fields,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: errorMessage,
      outcome: outcome,
    );
  }
}
