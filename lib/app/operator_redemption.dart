import 'package:conecta/app/app_dependencies.dart';
import 'package:conecta/features/redemption/domain/choose_redemption_operator.dart';
import 'package:conecta/features/redemption/domain/find_nearby_customers.dart';
import 'package:conecta/features/redemption/domain/list_my_redemptions.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/domain/pair_with_customer.dart';
import 'package:conecta/features/redemption/domain/prepare_redemption.dart';
import 'package:conecta/features/redemption/domain/redemption_operator.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/domain/redemption_status.dart';
import 'package:conecta/features/redemption/domain/request_redemption.dart';
import 'package:conecta/features/redemption/presentation/awaiting_confirmation_cubit.dart';
import 'package:conecta/features/redemption/presentation/awaiting_confirmation_page.dart';
import 'package:conecta/features/redemption/presentation/choose_operator_cubit.dart';
import 'package:conecta/features/redemption/presentation/customer_order_cubit.dart';
import 'package:conecta/features/redemption/presentation/customer_order_page.dart';
import 'package:conecta/features/redemption/presentation/nearby_customers_cubit.dart';
import 'package:conecta/features/redemption/presentation/nearby_customers_page.dart';
import 'package:conecta/features/redemption/presentation/operator_choice_sheet.dart';
import 'package:conecta/features/redemption/presentation/prepare_redemption_cubit.dart';
import 'package:conecta/features/redemption/presentation/receipt_page.dart';
import 'package:conecta/features/redemption/presentation/redemption_not_completed_page.dart';
import 'package:conecta/features/redemption/presentation/redemption_preparation.dart';
import 'package:conecta/features/redemption/presentation/select_operator_page.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

Future<void> openOperatorRedemption(BuildContext context) async {
  final flow = _OperatorRedemption(
    context.read<AppDependencies>(),
    Navigator.of(context, rootNavigator: true),
  );

  if (await flow.prepare()) {
    final operator = await flow.chooseOperator();

    if (operator != null) {
      await flow.findCustomer(operator);
      await flow.release(operator);
    }
  }
}

class _OperatorRedemption {
  _OperatorRedemption(this._dependencies, this._navigator);

  final AppDependencies _dependencies;
  final NavigatorState _navigator;

  RequestRedemption get _requestRedemption =>
      RequestRedemption(_dependencies.redemptionRepository);

  Future<bool> prepare() async {
    final ready = await _navigator.push<bool>(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => BlocProvider(
          create: (_) => PrepareRedemptionCubit(
            prepareRedemption: PrepareRedemption(
              _dependencies.preferencesRepository,
              _dependencies.redemptionPermissions,
            ),
          )..load(),
          child: RedemptionPreparation(
            onReady: () => _navigator.pop(true),
            onCancel: () => _navigator.pop(false),
          ),
        ),
      ),
    );

    return ready ?? false;
  }

  Future<void> release(RedemptionOperator operator) {
    return ChooseRedemptionOperator(_dependencies.operatorAccess)
        .release(operator);
  }

  Future<RedemptionOperator?> chooseOperator() async {
    final session = await _dependencies.authRepository.currentSession();
    final cubit = ChooseOperatorCubit(
      chooseRedemptionOperator: ChooseRedemptionOperator(
        _dependencies.operatorAccess,
      ),
      currentUserId: session?.userId ?? '',
    );

    try {
      await cubit.load();

      final current = cubit.state.current;

      if (current == null) {
        return await _selectOperator(cubit);
      }

      final other = await _asksForOther(current.name);

      if (other == null) {
        return null;
      }

      return other ? await _selectOperator(cubit) : current;
    } finally {
      await cubit.close();
    }
  }

  Future<bool?> _asksForOther(String currentName) {
    return showCupertinoModalPopup<bool>(
      context: _navigator.context,
      builder: (context) => OperatorChoiceSheet(
        currentName: currentName,
        onContinue: () => Navigator.of(context).pop(false),
        onOther: () => Navigator.of(context).pop(true),
        onCancel: () => Navigator.of(context).pop(),
      ),
    );
  }

  Future<RedemptionOperator?> _selectOperator(ChooseOperatorCubit cubit) {
    return _navigator.push<RedemptionOperator>(
      CupertinoPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: SelectOperatorPage(
            onChosen: _navigator.pop,
            onCancel: _navigator.pop,
          ),
        ),
      ),
    );
  }

  Future<void> findCustomer(RedemptionOperator operator) {
    return _navigator.push(
      CupertinoPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => NearbyCustomersCubit(
            findNearbyCustomers: FindNearbyCustomers(
              _dependencies.presenceScanner,
              _dependencies.redemptionRepository,
            ),
          )..start(),
          child: Builder(
            builder: (context) => NearbyCustomersPage(
              operatorName: operator.name,
              onChosen: (customer) => _showOrder(
                operator,
                customer,
                context.read<NearbyCustomersCubit>(),
              ),
              onCancel: _backHome,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showOrder(
    RedemptionOperator operator,
    NearbyCustomer customer,
    NearbyCustomersCubit nearby,
  ) async {
    final notice = await _navigator.push<String>(
      CupertinoPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => CustomerOrderCubit(
            requestRedemption: _requestRedemption,
            pairWithCustomer: PairWithCustomer(
              _dependencies.redemptionRepository,
            ),
            operator: operator,
            customer: customer,
          )..start(),
          child: CustomerOrderPage(
            customer: customer,
            onSent: (id, total) => _await(operator, customer, id, total),
            onExit: _navigator.pop,
          ),
        ),
      ),
    );

    if (notice != null && !nearby.isClosed) {
      nearby.notify(notice);
    }
  }

  void _await(
    RedemptionOperator operator,
    NearbyCustomer customer,
    String id,
    Decimal total,
  ) {
    _navigator.push(
      CupertinoPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => AwaitingConfirmationCubit(
            requestRedemption: _requestRedemption,
            operator: operator,
            redemptionId: id,
          )..start(),
          child: AwaitingConfirmationPage(
            customerName: customer.name,
            total: total,
            onFinished: (outcome) => _finish(id, outcome),
          ),
        ),
      ),
    );
  }

  Future<void> _finish(String id, RedemptionOutcome outcome) async {
    if (outcome.status == RedemptionStatus.completed) {
      final receipt = await ListMyRedemptions(
        _dependencies.redemptionRepository,
      ).receipt(id);

      await _navigator.push(
        CupertinoPageRoute<void>(
          builder: (_) => ReceiptPage(receipt: receipt, onDone: _backHome),
        ),
      );

      return;
    }

    await _navigator.push(
      CupertinoPageRoute<void>(
        builder: (_) => RedemptionNotCompletedPage(
          reason: outcome.reason,
          actionLabel: 'Voltar ao início',
          onAction: _backHome,
        ),
      ),
    );
  }

  void _backHome() => _navigator.popUntil((route) => route.isFirst);
}
