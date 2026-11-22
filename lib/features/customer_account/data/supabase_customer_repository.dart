import 'package:conecta/core/domain/role.dart';
import 'package:conecta/core/domain/session.dart';
import 'package:conecta/features/customer_account/domain/account_holder.dart';
import 'package:conecta/features/customer_account/domain/customer_registration.dart';
import 'package:conecta/features/customer_account/domain/customer_repository.dart';
import 'package:conecta/features/customer_account/domain/registration_errors.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Session;

class SupabaseCustomerRepository implements CustomerRepository {
  const SupabaseCustomerRepository(this._client);

  static const _conflict = 409;

  final SupabaseClient _client;

  @override
  Future<Session> register(CustomerRegistration registration) async {
    try {
      final response = await _client.functions.invoke(
        'register-customer',
        body: _body(registration),
      );
      final data = response.data as Map<String, Object?>;

      await _client.auth.setSession(data['refresh_token']! as String);

      return Session(userId: data['user_id']! as String, role: Role.customer);
    } on FunctionException catch (error) {
      if (error.status != _conflict) {
        rethrow;
      }

      final details = error.details as Map<String, Object?>?;

      throw details?['reason'] == 'email_in_use'
          ? const EmailAlreadyInUse()
          : const AccountAlreadyExists();
    }
  }

  @override
  Future<bool> marketingConsent() {
    return _client.rest.rpc<bool>('marketing_consent');
  }

  @override
  Future<void> recordMarketingConsent({required bool granted}) {
    return _client.rest.rpc<void>(
      'set_marketing_consent',
      params: {'p_granted': granted},
    );
  }

  @override
  Future<void> deleteAccount() async {
    await _client.functions.invoke('delete-account');
    await _client.auth.signOut(scope: SignOutScope.local);
  }

  static Map<String, Object?> _body(CustomerRegistration registration) {
    final address = registration.address;

    return {
      ..._holder(registration.holder),
      'phone': registration.phone,
      'email': registration.email,
      'postal_code': address.postalCode,
      'street': address.street,
      'district': address.district,
      'city': address.city,
      'state': address.state,
      'password': registration.password.value,
      'terms_version': registration.acceptedTermsVersion,
      'marketing_consent': registration.marketingConsent,
    };
  }

  static Map<String, Object?> _holder(AccountHolder holder) {
    return switch (holder) {
      IndividualHolder() => {
        'cpf': holder.cpf.value,
        'name': holder.name,
        'last_name': holder.lastName,
      },
      CompanyHolder(:final data) => {
        'cnpj': holder.cnpj.value,
        'legal_name': data.legalName,
        'trade_name': data.tradeName,
        'registration_status': data.registrationStatus,
      },
    };
  }
}
