import 'dart:async';

import 'package:conecta/core/presentation/components/bar_button.dart';
import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:conecta/core/presentation/components/error_message.dart';
import 'package:conecta/core/presentation/components/initials_avatar.dart';
import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:conecta/features/redemption/domain/nearby_customer.dart';
import 'package:conecta/features/redemption/domain/pairing_stage.dart';
import 'package:conecta/features/redemption/presentation/nearby_customers_cubit.dart';
import 'package:conecta/features/redemption/presentation/pairing_label.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NearbyCustomersPage extends StatelessWidget {
  const NearbyCustomersPage({
    required this.operatorName,
    required this.onChosen,
    required this.onCancel,
    super.key,
  });

  final String operatorName;
  final ValueChanged<NearbyCustomer> onChosen;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final secondary = TextStyle(
      color: ConectaTheme.secondaryTextColor.resolveFrom(context),
    );

    return CupertinoPageScaffold(
      navigationBar: ConectaNavigationBar(
        automaticallyImplyLeading: false,
        leading: BarButton.text('Cancelar', onPressed: onCancel),
        title: 'Resgatar pontos',
      ),
      child: SafeArea(
        child: BlocBuilder<NearbyCustomersCubit, NearbyCustomersState>(
          builder: (context, state) => ListView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Clientes próximos',
                      style: CupertinoTheme.of(context)
                          .textTheme
                          .navLargeTitleTextStyle
                          .copyWith(fontSize: 28),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Operador: $operatorName',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    const PairingLabel(
                      stage: PairingStage.searching,
                      text: 'Procurando clientes',
                    ),
                    if (state.notice case final notice?)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(notice, style: secondary),
                      ),
                    const SizedBox(height: 12),
                    if (state.bluetoothOff)
                      const ErrorMessage(
                        'Ligue o Bluetooth para procurar os clientes.',
                      )
                    else
                      _SearchingLabel(style: secondary),
                  ],
                ),
              ),
              _CustomerList(customers: state.customers, onChosen: onChosen),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Peça ao cliente para abrir o Conecta e tocar em '
                      'Resgatar pontos.',
                      style: secondary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Mantenha esta tela aberta durante a busca.',
                      style: secondary,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchingLabel extends StatefulWidget {
  const _SearchingLabel({required this.style});

  final TextStyle style;

  @override
  State<_SearchingLabel> createState() => _SearchingLabelState();
}

class _SearchingLabelState extends State<_SearchingLabel> {
  static const _step = Duration(milliseconds: 600);

  late final Timer _timer;
  var _dots = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      _step,
      (_) => setState(() => _dots = (_dots + 1) % 4),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text('Procurando aparelhos${'.' * _dots}', style: widget.style);
  }
}

class _CustomerList extends StatefulWidget {
  const _CustomerList({required this.customers, required this.onChosen});

  final List<NearbyCustomer> customers;
  final ValueChanged<NearbyCustomer> onChosen;

  @override
  State<_CustomerList> createState() => _CustomerListState();
}

class _CustomerListState extends State<_CustomerList> {
  static const _transition = Duration(milliseconds: 300);

  final _listKey = GlobalKey<AnimatedListState>();
  final _shown = <NearbyCustomer>[];

  @override
  void didUpdateWidget(_CustomerList oldWidget) {
    super.didUpdateWidget(oldWidget);

    final tokens = {for (final customer in widget.customers) customer.token};

    for (var index = _shown.length - 1; index >= 0; index--) {
      if (!tokens.contains(_shown[index].token)) {
        final removed = _shown.removeAt(index);

        _listKey.currentState!.removeItem(
          index,
          (context, animation) => _row(removed, animation),
          duration: _transition,
        );
      }
    }

    for (final (index, customer) in widget.customers.indexed) {
      final current = _shown.indexWhere((item) => item.token == customer.token);

      if (current == -1) {
        _shown.insert(index, customer);
        _listKey.currentState!.insertItem(index, duration: _transition);
      } else {
        _shown
          ..removeAt(current)
          ..insert(index, customer);
      }
    }
  }

  Widget _row(NearbyCustomer customer, Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: SizeTransition(
        sizeFactor: animation,
        child: CupertinoListTile(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 14, 12),
          leading: InitialsAvatar(customer.name),
          leadingSize: 40,
          title: Text(customer.name),
          trailing: const CupertinoListTileChevron(),
          onTap: () => widget.onChosen(customer),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: AnimatedList(
        key: _listKey,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        initialItemCount: _shown.length,
        itemBuilder: (context, index, animation) =>
            _row(_shown[index], animation),
      ),
    );
  }
}
