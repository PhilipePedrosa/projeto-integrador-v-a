import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/formats.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/redemption_outcome.dart';
import 'package:conecta/features/redemption/presentation/awaiting_confirmation_cubit.dart';
import 'package:conecta/features/redemption/presentation/device_link_animation.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AwaitingConfirmationPage extends StatelessWidget {
  const AwaitingConfirmationPage({
    required this.customerName,
    required this.total,
    required this.onFinished,
    super.key,
  });

  final String customerName;
  final Decimal total;
  final ValueChanged<RedemptionOutcome> onFinished;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AwaitingConfirmationCubit, AwaitingConfirmationState>(
      listenWhen: (previous, current) =>
          previous.outcome == null && current.outcome != null,
      listener: (context, state) => onFinished(state.outcome!),
      builder: (context, state) => PopScope(
        canPop: false,
        child: CupertinoPageScaffold(
          navigationBar: const ConectaNavigationBar(
            automaticallyImplyLeading: false,
            title: 'Resgatar pontos',
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(child: Center(child: DeviceLinkAnimation())),
                  Text(
                    'Aguardando o cliente',
                    textAlign: TextAlign.center,
                    style: CupertinoTheme.of(context)
                        .textTheme
                        .navLargeTitleTextStyle
                        .copyWith(fontSize: 26),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '$customerName precisa confirmar o resgate de '
                    '${formatDecimal(total)} pontos no próprio aparelho.',
                    style: TextStyle(
                      color: ConectaTheme.secondaryTextColor.resolveFrom(
                        context,
                      ),
                    ),
                  ),
                  const Spacer(),
                  CupertinoButton.tinted(
                    onPressed: state.isCancelling
                        ? null
                        : context.read<AwaitingConfirmationCubit>().cancel,
                    child: Text(
                      'Cancelar resgate',
                      style: TextStyle(
                        color: ConectaTheme.errorColor.resolveFrom(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
