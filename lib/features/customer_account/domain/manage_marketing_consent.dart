import 'package:conecta/features/customer_account/domain/customer_repository.dart';

class ManageMarketingConsent {
  const ManageMarketingConsent(this._repository);

  final CustomerRepository _repository;

  Future<bool> current() => _repository.marketingConsent();

  Future<void> change({required bool granted}) {
    return _repository.recordMarketingConsent(granted: granted);
  }
}
