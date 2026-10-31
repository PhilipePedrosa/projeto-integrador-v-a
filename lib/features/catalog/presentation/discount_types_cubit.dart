import 'dart:async';

import 'package:conecta/core/domain/discount_type.dart';
import 'package:conecta/features/catalog/domain/get_discount_types.dart';
import 'package:conecta/features/catalog/presentation/discount_types_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DiscountTypesCubit extends Cubit<DiscountTypesState> {
  DiscountTypesCubit({required this._getDiscountTypes})
    : super(const DiscountTypesState());

  final GetDiscountTypes _getDiscountTypes;
  StreamSubscription<List<DiscountType>>? _subscription;

  void load() {
    _subscription = _getDiscountTypes.execute().listen(
      (types) => emit(DiscountTypesState(discountTypes: types)),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();

    return super.close();
  }
}
