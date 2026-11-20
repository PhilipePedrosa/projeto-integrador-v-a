import 'package:conecta/core/presentation/components/redeem_button.dart';
import 'package:flutter/cupertino.dart';

class AttendantHomePage extends StatelessWidget {
  const AttendantHomePage({required this.onRedeem, super.key});

  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      child: CustomScrollView(
        slivers: [
          const CupertinoSliverNavigationBar(largeTitle: Text('Início')),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: RedeemButton(onPressed: onRedeem),
            ),
          ),
        ],
      ),
    );
  }
}
