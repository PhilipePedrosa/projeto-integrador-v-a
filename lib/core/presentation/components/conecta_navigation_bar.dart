import 'package:conecta/core/presentation/components/bar_button.dart';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class ConectaNavigationBar extends StatelessWidget
    implements ObstructingPreferredSizeWidget {
  const ConectaNavigationBar({
    required this.title,
    this.leading,
    this.actions = const [],
    this.automaticallyImplyLeading = true,
    this.largeTitleController,
    super.key,
  });

  static const _height = 56.0;
  static const _maxTextScale = 1.235;
  static const _blurSigma = 12.0;
  static const _transparent = Color(0x00000000);

  final String title;
  final Widget? leading;
  final List<Widget> actions;
  final bool automaticallyImplyLeading;
  final GlassLargeTitleController? largeTitleController;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  bool shouldFullyObstruct(BuildContext context) =>
      GlassAccessibilityData.of(context).reduceTransparency;

  @override
  Widget build(BuildContext context) {
    final opaque = shouldFullyObstruct(context);
    final bar = MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: _systemTextScaler(context)),
      child: GlassAppBar(
        title: Text(title),
        leading: leading ?? _impliedLeading(context),
        actions: actions.isEmpty ? null : actions,
        toolbarHeight: _height,
        largeTitleController: largeTitleController,
        backgroundColor: opaque
            ? CupertinoColors.systemBackground.resolveFrom(context)
            : _transparent,
      ),
    );

    if (opaque) {
      return bar;
    }

    return Stack(
      children: [
        const Positioned.fill(child: ProgressiveBlur(maxSigma: _blurSigma)),
        bar,
      ],
    );
  }

  TextScaler _systemTextScaler(BuildContext context) {
    final view = MediaQueryData.fromView(View.of(context));

    return view.textScaler.clamp(maxScaleFactor: _maxTextScale);
  }

  Widget? _impliedLeading(BuildContext context) {
    final route = ModalRoute.of(context);
    if (!automaticallyImplyLeading || route == null || !route.canPop) {
      return null;
    }

    return ConectaBackButton(
      closes: route is PageRoute && route.fullscreenDialog,
    );
  }
}

class ConectaBackButton extends StatelessWidget {
  const ConectaBackButton({this.closes = false, this.onPressed, super.key});

  final bool closes;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return BarButton.icon(
      closes ? CupertinoIcons.xmark : CupertinoIcons.chevron_back,
      label: closes ? 'Fechar' : 'Voltar',
      onPressed: onPressed ?? () => Navigator.maybePop(context),
    );
  }
}

class ConectaLargeTitle extends StatelessWidget {
  const ConectaLargeTitle(this.text, {required this.controller, super.key});

  static const _padding = EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8);

  final String text;
  final GlassLargeTitleController controller;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      sliver: GlassLargeTitle(
        text: text,
        controller: controller,
        padding: _padding,
      ),
    );
  }
}
