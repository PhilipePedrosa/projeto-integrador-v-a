import 'package:conecta/core/domain/address.dart';
import 'package:conecta/features/customer_account/domain/customer_account.dart';
import 'package:conecta/features/customer_account/domain/profile_changes.dart';
import 'package:conecta/features/customer_account/domain/profile_repository.dart';

class ManageAccount {
  const ManageAccount(this._repository);

  final ProfileRepository _repository;

  Stream<CustomerAccount?> watch() => _repository.watch();

  Future<void> synchronize() => _repository.synchronize();

  Future<int> pendingChanges() => _repository.pendingChanges();

  Future<DateTime?> lastSynchronizedAt() => _repository.lastSynchronizedAt();

  Future<SaveOutcome> update(ProfileChanges changes) {
    final address = changes.address;

    return _repository.save(
      ProfileChanges(
        name: changes.name?.trim(),
        lastName: changes.lastName?.trim(),
        phone: changes.phone,
        email: changes.email.trim(),
        address: Address(
          postalCode: address.postalCode,
          street: address.street.trim(),
          district: address.district.trim(),
          city: address.city,
          state: address.state,
        ),
      ),
    );
  }
}
