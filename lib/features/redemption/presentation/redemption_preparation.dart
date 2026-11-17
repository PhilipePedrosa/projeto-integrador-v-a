import 'package:conecta/features/redemption/domain/redemption_step.dart';
import 'package:conecta/features/redemption/presentation/prepare_redemption_cubit.dart';
import 'package:conecta/features/redemption/presentation/prepare_redemption_state.dart';
import 'package:conecta/features/redemption/presentation/redemption_permission_views.dart';
import 'package:conecta/features/redemption/presentation/redemption_tutorial.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RedemptionPreparation extends StatefulWidget {
  const RedemptionPreparation({
    required this.onReady,
    required this.onCancel,
    super.key,
  });

  final VoidCallback onReady;
  final VoidCallback onCancel;

  @override
  State<RedemptionPreparation> createState() => _RedemptionPreparationState();
}

class _RedemptionPreparationState extends State<RedemptionPreparation> {
  late final AppLifecycleListener _lifecycle;

  void _checkAgain() {
    final cubit = context.read<PrepareRedemptionCubit>();

    if (cubit.state.step == RedemptionStep.permissionDenied) {
      cubit.load();
    }
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _checkAgain);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PrepareRedemptionCubit>();

    return BlocConsumer<PrepareRedemptionCubit, PrepareRedemptionState>(
      listenWhen: (previous, current) => current.step == RedemptionStep.ready,
      listener: (context, state) => widget.onReady(),
      builder: (context, state) => switch (state.step) {
        RedemptionStep.tutorial => RedemptionTutorial(
          onFinished: cubit.finishTutorial,
        ),
        RedemptionStep.permissionRequest => PermissionRequestView(
          onContinue: cubit.requestPermission,
          onCancel: widget.onCancel,
        ),
        RedemptionStep.permissionDenied => PermissionDeniedView(
          onOpenSettings: cubit.openSettings,
          onClose: widget.onCancel,
        ),
        RedemptionStep.ready ||
        null => const CupertinoPageScaffold(child: SizedBox.expand()),
      },
    );
  }
}
