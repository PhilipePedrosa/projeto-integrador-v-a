import 'package:conecta/core/domain/fuel.dart';
import 'package:flutter/foundation.dart';

@immutable
class DiscountFormState {
  const DiscountFormState({
    required this.editing,
    this.fuels = const [],
    this.amount = '',
    this.fuelId,
    this.milestone = '',
    this.validity = '',
    this.nonCumulative = false,
    this.amountError,
    this.fuelError,
    this.milestoneError,
    this.validityError,
    this.errorMessage,
    this.isBusy = false,
    this.done = false,
  });

  final bool editing;
  final List<Fuel> fuels;
  final String amount;
  final String? fuelId;
  final String milestone;
  final String validity;
  final bool nonCumulative;
  final String? amountError;
  final String? fuelError;
  final String? milestoneError;
  final String? validityError;
  final String? errorMessage;
  final bool isBusy;
  final bool done;

  String? get fuelName {
    for (final fuel in fuels) {
      if (fuel.id == fuelId) {
        return fuel.name;
      }
    }

    return null;
  }

  DiscountFormState copyWith({
    List<Fuel>? fuels,
    String? amount,
    String? fuelId,
    String? milestone,
    String? validity,
    bool? nonCumulative,
    String? amountError,
    String? fuelError,
    String? milestoneError,
    String? validityError,
    String? errorMessage,
    bool? isBusy,
    bool? done,
  }) {
    return DiscountFormState(
      editing: editing,
      fuels: fuels ?? this.fuels,
      amount: amount ?? this.amount,
      fuelId: fuelId ?? this.fuelId,
      milestone: milestone ?? this.milestone,
      validity: validity ?? this.validity,
      nonCumulative: nonCumulative ?? this.nonCumulative,
      amountError: amountError,
      fuelError: fuelError,
      milestoneError: milestoneError,
      validityError: validityError,
      errorMessage: errorMessage,
      isBusy: isBusy ?? this.isBusy,
      done: done ?? this.done,
    );
  }
}
