import 'dart:async';

import 'package:flutter/foundation.dart'
    show clampDouble, precisionErrorTolerance;
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

class AppScrollBehavior extends BaseScrollBehavior {
  const AppScrollBehavior({super.scrollbarPadding});

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    final base = super.buildOverscrollIndicator(context, child, details);
    final platform = getPlatform(context);
    if (platform != TargetPlatform.windows &&
        platform != TargetPlatform.linux) {
      return base;
    }
    final scrollable = switch (context) {
      StatefulElement(state: final ScrollableState state) => state,
      _ => null,
    };
    if (scrollable == null) {
      return base;
    }
    return _SmoothScrollTarget(
      scrollable: scrollable,
      direction: details.direction,
      pointerAxisModifiers: pointerAxisModifiers,
      child: base,
    );
  }
}

class SmoothWheelScope extends StatelessWidget {
  const SmoothWheelScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _SmoothWheelHost(
      disableAnimations: MediaQuery.disableAnimationsOf(context),
      child: ScrollConfiguration(
        behavior: const AppScrollBehavior(),
        child: child,
      ),
    );
  }
}

class _SmoothWheelHost extends SingleChildRenderObjectWidget {
  const _SmoothWheelHost({
    required this.disableAnimations,
    required super.child,
  });

  final bool disableAnimations;

  @override
  _RenderSmoothWheelHost createRenderObject(BuildContext context) =>
      _RenderSmoothWheelHost(disableAnimations: disableAnimations);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSmoothWheelHost renderObject,
  ) {
    renderObject.disableAnimations = disableAnimations;
  }
}

class _RenderSmoothWheelHost extends RenderProxyBox {
  _RenderSmoothWheelHost({required this.disableAnimations});

  bool disableAnimations;
  final _hitTargets = <_RenderSmoothScrollTarget>[];

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) {
      return false;
    }
    result.add(BoxHitTestEntry(this, position));
    final start = result.path.length;
    hitTestChildren(result, position: position);
    _collectTargets(result.path.skip(start));
    return true;
  }

  void _collectTargets(Iterable<HitTestEntry> entries) {
    _hitTargets.clear();
    var seenViewport = false;
    var pendingScrollListener = false;
    for (final entry in entries) {
      final target = entry.target;
      if (target is RenderAbstractViewport) {
        if (pendingScrollListener) {
          break;
        }
        seenViewport = true;
      } else if (target is RenderPointerListener &&
          target.onPointerSignal != null) {
        if (!seenViewport) {
          break;
        }
        seenViewport = false;
        pendingScrollListener = true;
      } else if (target is _RenderSmoothScrollTarget && pendingScrollListener) {
        _hitTargets.add(target);
        pendingScrollListener = false;
      }
    }
  }

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (disableAnimations ||
        event is! PointerScrollEvent ||
        event.kind != PointerDeviceKind.mouse) {
      return;
    }
    for (final target in _hitTargets) {
      if (target.attached && target.tryRegister(event)) {
        return;
      }
    }
  }
}

class _SmoothScrollTarget extends SingleChildRenderObjectWidget {
  const _SmoothScrollTarget({
    required this.scrollable,
    required this.direction,
    required this.pointerAxisModifiers,
    required super.child,
  });

  final ScrollableState scrollable;
  final AxisDirection direction;
  final Set<LogicalKeyboardKey> pointerAxisModifiers;

  @override
  _RenderSmoothScrollTarget createRenderObject(BuildContext context) =>
      _RenderSmoothScrollTarget(
        scrollable: scrollable,
        direction: direction,
        pointerAxisModifiers: pointerAxisModifiers,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSmoothScrollTarget renderObject,
  ) {
    renderObject
      ..scrollable = scrollable
      ..direction = direction
      ..pointerAxisModifiers = pointerAxisModifiers;
  }
}

class _RenderSmoothScrollTarget extends RenderProxyBox {
  _RenderSmoothScrollTarget({
    required this.scrollable,
    required this.direction,
    required this.pointerAxisModifiers,
  });

  static const _wheelDuration = Duration(milliseconds: 150);

  ScrollableState scrollable;
  AxisDirection direction;
  Set<LogicalKeyboardKey> pointerAxisModifiers;

  int _animationId = 0;
  bool _animating = false;
  double? _target;

  @override
  void detach() {
    _animationId++;
    _animating = false;
    _target = null;
    super.detach();
  }

  double _deltaFor(PointerScrollEvent event) {
    final flipAxes = HardwareKeyboard.instance.logicalKeysPressed.any(
      pointerAxisModifiers.contains,
    );
    final horizontal = axisDirectionToAxis(direction) == Axis.horizontal;
    var delta = switch ((horizontal, flipAxes)) {
      (true, false) || (false, true) => event.scrollDelta.dx,
      (false, false) || (true, true) => event.scrollDelta.dy,
    };
    if (axisDirectionIsReversed(direction)) {
      delta = -delta;
    }
    return delta;
  }

  double _resolveBase(double current, double delta) {
    final previous = _target;
    if (!_animating || previous == null) {
      return current;
    }
    final remaining = previous - current;
    if (remaining == 0 || (remaining > 0) != (delta > 0)) {
      return current;
    }
    return previous;
  }

  bool tryRegister(PointerScrollEvent event) {
    if (!scrollable.mounted) {
      return false;
    }
    final position = scrollable.position;
    if (position is PageMetrics ||
        !position.hasContentDimensions ||
        !position.physics.shouldAcceptUserOffset(position)) {
      return false;
    }
    final delta = _deltaFor(event);
    if (delta == 0) {
      return false;
    }
    final current = position.pixels;
    final target = clampDouble(
      _resolveBase(current, delta) + delta,
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - current).abs() < precisionErrorTolerance) {
      return false;
    }
    GestureBinding.instance.pointerSignalResolver.register(
      event,
      (_) => _scrollBy(delta),
    );
    return true;
  }

  void _scrollBy(double delta) {
    if (!attached || !scrollable.mounted) {
      return;
    }
    final position = scrollable.position;
    if (!position.hasContentDimensions) {
      return;
    }
    final current = position.pixels;
    final target = clampDouble(
      _resolveBase(current, delta) + delta,
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - current).abs() < precisionErrorTolerance) {
      _animating = false;
      _target = null;
      return;
    }
    final id = ++_animationId;
    _animating = true;
    _target = target;
    unawaited(
      position
          .animateTo(
            target,
            duration: _wheelDuration,
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
            if (_animationId == id) {
              _animating = false;
              _target = null;
            }
          }),
    );
  }
}
