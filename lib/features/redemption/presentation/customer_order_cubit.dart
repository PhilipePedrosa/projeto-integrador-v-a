import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/domain/redemption_errors.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:conecta/features/redemption/presentation/customer_order_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/redemption/presentation/customer_order_state.dart';

class CustomerOrderCubit extends Cubit<CustomerOrderState> {
  CustomerOrderCubit({
    required this._requestRedemption,
    required this._operator,
    required this._customer,
  }) : super(const CustomerOrderState());

  static const customerGone =
      'O cliente saiu da tela de resgate. Peça para ele tocar em Resgatar '
      'pontos de novo.';
  static const sendFailed = 'Não foi possível enviar. Tente de novo.';

  final RequestRedemption _requestRedemption;
  final RedemptionOperator _operator;
  final NearbyCustomer _customer;

  Future<void> send() async {
    emit(const CustomerOrderState(isBusy: true));

    try {
      final id = await _requestRedemption.send(_operator, _customer.token);

      emit(CustomerOrderState(sentId: id));
    } on CustomerGone {
      emit(const CustomerOrderState(errorMessage: customerGone));
    } on Exception {
      emit(const CustomerOrderState(errorMessage: sendFailed));
    }
  }
}
