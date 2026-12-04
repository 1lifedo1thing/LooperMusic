import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The page behind an open bottom sheet recedes into a dimmed, rounded card
/// (docs/sheet-motion PLAN Phase 1b) and grows back as the sheet is dragged
/// down or closed. It follows each sheet route's animation, which the sheet's
/// drag moves, so it tracks the finger with no work at the call sites.
class SheetBackdrop extends StatelessWidget {
  const SheetBackdrop({super.key, required this.child});

  final Widget child;

  /// Register on the root navigator.
  static final NavigatorObserver observer = _SheetObserver();

  /// 0 = no sheet, 1 = a sheet fully open. Stacked sheets don't go deeper.
  static final ValueNotifier<double> depth = ValueNotifier(0);

  static final Map<Route<dynamic>, Animation<double>> _sheets = {};
  static final Expando<Animation<double>> _overrides = Expando();

  /// A sheet that moves itself instead of through its route (a
  /// DraggableScrollableSheet) hands its own 0..1 progress here.
  static void setProgress(Route<dynamic> route, Animation<double> progress) {
    _overrides[route] = progress;
    final old = _sheets[route];
    if (old == null) return;
    old.removeListener(_update);
    _sheets[route] = progress..addListener(_update);
    _update();
  }

  static void _add(ModalRoute<dynamic> route) {
    final animation = _overrides[route] ?? route.animation;
    if (animation == null || _sheets.containsKey(route)) return;
    _sheets[route] = animation..addListener(_update);
    // Drop it once the close animation is over, not at pop, so the page
    // zooms back in step with the sheet.
    route.animation!.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) _remove(route);
    });
    _update();
  }

  static void _remove(Route<dynamic> route) {
    _sheets.remove(route)?.removeListener(_update);
    _update();
  }

  static void _update() =>
      depth.value = _sheets.values.fold(0.0, (m, a) => math.max(m, a.value));

  static const _scaleDrop =
      0.08; // the card is ~92 % wide (video: 23 px of 576 a side)
  static const _radius = 24.0;
  static const _dim = 0.25;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final topPad = MediaQuery.paddingOf(context).top;
    final height = MediaQuery.sizeOf(context).height;
    // Scale about the point that puts the card's top just under the status bar.
    final originY = (-1 + 2 * topPad / (_scaleDrop * height)).clamp(-1.0, 1.0);
    return ColoredBox(
      color: Colors.black,
      child: ValueListenableBuilder<double>(
        valueListenable: depth,
        // The page itself is cached while a drag moves the card.
        child: RepaintBoundary(child: child),
        builder: (context, raw, page) {
          // Eased both ways: the route value is linear, which started and
          // stopped the zoom abruptly on open and close.
          final t = Curves.easeInOutCubic.transform(raw.clamp(0.0, 1.0));
          // Same tree at rest (keeps the page's state); every layer is a no-op at t = 0.
          return Transform.scale(
            scale: 1 - _scaleDrop * t,
            alignment: Alignment(0, originY),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_radius * t),
              clipBehavior: t == 0 ? Clip.none : Clip.antiAlias,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: t == 0
                    ? const BoxDecoration()
                    : BoxDecoration(
                        color: Colors.black.withValues(alpha: _dim * t),
                      ),
                child: page,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SheetObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // Only a sheet over the root page: the card is the root page, so a sheet
    // opened over a pushed page would zoom a page nobody can see.
    if (route is ModalBottomSheetRoute &&
        (previousRoute?.isFirst == true ||
            SheetBackdrop._sheets.containsKey(previousRoute))) {
      SheetBackdrop._add(route);
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      SheetBackdrop._remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (oldRoute != null) SheetBackdrop._remove(oldRoute);
  }
}
