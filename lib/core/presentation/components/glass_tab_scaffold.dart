import 'package:conecta/core/presentation/theme/conecta_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class GlassTabItem {
  const GlassTabItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class GlassTabScaffold extends StatefulWidget {
  const GlassTabScaffold({
    required this.items,
    required this.tabBuilder,
    this.controller,
    super.key,
  });

  final List<GlassTabItem> items;
  final IndexedWidgetBuilder tabBuilder;
  final CupertinoTabController? controller;

  @override
  State<GlassTabScaffold> createState() => _GlassTabScaffoldState();
}

class _GlassTabScaffoldState extends State<GlassTabScaffold> {
  static const _barHeight = 64.0;
  static const _labelSize = 11.0;

  CupertinoTabController? _ownController;
  late final List<bool> _visited = List.filled(widget.items.length, false);

  CupertinoTabController get _controller =>
      widget.controller ?? (_ownController ??= CupertinoTabController());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTabChanged);
  }

  @override
  void didUpdateWidget(GlassTabScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previous = oldWidget.controller ?? _ownController;
    if (previous != _controller) {
      previous?.removeListener(_onTabChanged);
      _controller.addListener(_onTabChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTabChanged);
    _ownController?.dispose();
    super.dispose();
  }

  void _onTabChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final selected = _controller.index;
    _visited[selected] = true;

    final media = MediaQuery.of(context);
    final bar = _bar(context, selected);
    final keepsSafeArea = defaultTargetPlatform == TargetPlatform.android;
    final reserved =
        bar.preferredSize.height + (keepsSafeArea ? media.padding.bottom : 0);

    return ColoredBox(
      color: CupertinoTheme.of(context).scaffoldBackgroundColor,
      child: Stack(
        children: [
          Positioned.fill(
            child: MediaQuery(
              data: media.copyWith(
                padding: media.padding.copyWith(bottom: reserved),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (var index = 0; index < widget.items.length; index++)
                    _tab(context, index, selected),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              left: false,
              right: false,
              bottom: keepsSafeArea,
              child: bar,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, int index, int selected) {
    final active = index == selected;

    return Offstage(
      offstage: !active,
      child: TickerMode(
        enabled: active,
        child: HeroMode(
          enabled: active,
          child: FocusScope(
            canRequestFocus: active,
            child: _visited[index]
                ? widget.tabBuilder(context, index)
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }

  GlassTabBar _bar(BuildContext context, int selected) {
    final theme = CupertinoTheme.of(context);
    final inactive = ConectaTheme.inactiveTabColor.resolveFrom(context);
    final labelGrowth =
        MediaQuery.textScalerOf(context).scale(_labelSize) - _labelSize;

    return GlassTabBar.bottom(
      selectedIndex: selected,
      onTabSelected: (index) => _controller.index = index,
      barHeight: _barHeight + labelGrowth,
      iconSize: ConectaTheme.tabIconSize,
      labelFontSize: _labelSize,
      selectedIconColor: theme.primaryColor,
      selectedLabelColor: theme.primaryColor,
      unselectedIconColor: inactive,
      unselectedLabelColor: inactive,
      tabs: [
        for (final item in widget.items)
          GlassTab(
            icon: Icon(item.icon),
            label: item.label,
            semanticLabel: item.label,
          ),
      ],
    );
  }
}
