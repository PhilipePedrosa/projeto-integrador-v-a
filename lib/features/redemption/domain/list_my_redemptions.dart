import 'package:conecta/features/redemption/domain/operator_redemption.dart';
import 'package:conecta/features/redemption/domain/receipt.dart';
import 'package:conecta/features/redemption/domain/redemption_repository.dart';

class ListMyRedemptions {
  const ListMyRedemptions(this._repository);

  final RedemptionRepository _repository;

  Future<List<OperatorRedemption>> today() => _repository.myRedemptionsToday();

  Future<Receipt> receipt(String id) => _repository.receipt(id);
}
