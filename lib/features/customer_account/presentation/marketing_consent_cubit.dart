import 'package:conecta/features/customer_account/domain/manage_marketing_consent.dart';
import 'package:conecta/features/customer_account/presentation/marketing_consent_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:conecta/features/customer_account/presentation/marketing_consent_state.dart';

class MarketingConsentCubit extends Cubit<MarketingConsentState> {
  MarketingConsentCubit({required this._manageMarketingConsent})
    : super(const MarketingConsentState());

  static const changeFailed =
      'Não foi possível salvar a sua escolha. Tente de novo.';

  final ManageMarketingConsent _manageMarketingConsent;

  Future<void> load() async {
    try {
      emit(
        MarketingConsentState(granted: await _manageMarketingConsent.current()),
      );
    } on Exception {
      return;
    }
  }

  Future<void> change({required bool granted}) async {
    final previous = state.granted;

    emit(MarketingConsentState(granted: granted, isBusy: true));

    try {
      await _manageMarketingConsent.change(granted: granted);
      emit(MarketingConsentState(granted: granted));
    } on Exception {
      emit(
        MarketingConsentState(granted: previous, errorMessage: changeFailed),
      );
    }
  }
}
