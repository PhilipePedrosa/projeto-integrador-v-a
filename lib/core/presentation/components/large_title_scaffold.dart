import 'package:conecta/core/presentation/components/conecta_navigation_bar.dart';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

typedef LargeTitleBuilder = Widget Function(
  BuildContext context,
  ScrollController scrollController,
  Widget largeTitle,
);

class LargeTitleScaffold extends StatefulWidget {
  const LargeTitleScaffold({
    required this.title,
    required this.builder,
    this.backgroundColor,
    super.key,
  });

  final String title;
  final LargeTitleBuilder builder;
  final Color? backgroundColor;

  @override
  State<LargeTitleScaffold> createState() => _LargeTitleScaffoldState();
}

class _LargeTitleScaffoldState extends State<LargeTitleScaffold> {
  final _controller = GlassLargeTitleController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: widget.backgroundColor,
      navigationBar: ConectaNavigationBar(
        title: widget.title,
        largeTitleController: _controller,
      ),
      child: widget.builder(
        context,
        _controller.scrollController,
        ConectaLargeTitle(widget.title, controller: _controller),
      ),
    );
  }
}
