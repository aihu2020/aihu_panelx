import 'dart:ui' as ui;

import 'package:fl_clash/ui/background.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart'
    hide generateGroup, generateSection;
import 'package:prism_ui/prism_ui.dart'
    as prism
    show generateGroup, generateSection;

enum CardMode { frosted, original, liquidGlass }

const _frostedCardOpacity = 0.70;
const _liquidGlassCardOpacity = 0.52;
const _cardGlassGroup = Object();

class CardModeScope extends InheritedWidget {
  const CardModeScope({super.key, required this.mode, required super.child});

  final CardMode mode;

  static CardMode of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CardModeScope>()?.mode ??
      CardMode.frosted;

  @override
  bool updateShouldNotify(CardModeScope oldWidget) => mode != oldWidget.mode;
}

ColorScheme applyCardModeColorScheme(ColorScheme scheme, CardMode mode) {
  final alpha = switch (mode) {
    CardMode.original => null,
    CardMode.frosted => _frostedCardOpacity,
    CardMode.liquidGlass => _liquidGlassCardOpacity,
  };
  if (alpha == null) {
    return scheme;
  }
  return scheme.brightness == Brightness.dark
      ? scheme.copyWith(
          surfaceContainer: scheme.surfaceContainer.withValues(alpha: alpha),
        )
      : scheme.copyWith(
          surfaceBright: scheme.surfaceBright.withValues(alpha: alpha),
        );
}

ColorScheme _transparentCardColorScheme(ColorScheme scheme) {
  return scheme.brightness == Brightness.dark
      ? scheme.copyWith(surfaceContainer: Colors.transparent)
      : scheme.copyWith(surfaceBright: Colors.transparent);
}

BorderSide _frostedBorderSide(ColorScheme colorScheme) {
  final dark = colorScheme.brightness == Brightness.dark;
  return BorderSide(
    color: Colors.white.withValues(alpha: dark ? 0.12 : 0.42),
    width: 0.75,
  );
}

LiquidGlassStyle _cardLiquidGlassStyle(ColorScheme colorScheme) {
  final dark = colorScheme.brightness == Brightness.dark;
  return LiquidGlassStyle.menu(colorScheme).copyWith(
    tint: (dark ? colorScheme.surfaceContainer : colorScheme.surfaceBright)
        .withValues(alpha: 0.48),
    blur: 14,
    refraction: 28,
    bevel: 18,
    rim: 0.32,
    rimWidth: 1.2,
    rimTail: 0.17,
    rimFocus: 1,
    rimAdded: 0.38,
    hairline: dark ? 0 : 0.22,
    hairlineSide: 0.55,
  );
}

class AppCardBackdrop extends StatelessWidget {
  const AppCardBackdrop({
    super.key,
    required this.borderRadius,
    this.padding,
    this.clipBehavior = Clip.none,
    this.side = BorderSide.none,
    this.shadows = const [],
    required this.child,
  });

  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Clip clipBehavior;
  final BorderSide side;
  final List<BoxShadow> shadows;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mode = CardModeScope.of(context);
    final colorScheme = context.colorScheme;
    final shape = AppShape.of(borderRadius);
    Widget content = padding == null
        ? child
        : Padding(padding: padding!, child: child);
    if (clipBehavior != Clip.none) {
      content = ClipRSuperellipse(
        borderRadius: borderRadius,
        clipBehavior: clipBehavior,
        child: content,
      );
    }
    if (side != BorderSide.none) {
      content = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(shape: shape.copyWith(side: side)),
        child: content,
      );
    }
    switch (mode) {
      case CardMode.original:
        return Container(
          decoration: ShapeDecoration(
            color: SurfaceLevel.card.colorOf(colorScheme),
            shape: shape,
            shadows: shadows.isEmpty ? null : shadows,
          ),
          child: content,
        );
      case CardMode.frosted:
        final fill = SurfaceLevel.card
            .colorOf(colorScheme)
            .withValues(alpha: _frostedCardOpacity);
        final border = side == BorderSide.none
            ? _frostedBorderSide(colorScheme)
            : BorderSide.none;
        final backdrop = Positioned.fill(
          child: _FrostedBackdrop(
            borderRadius: borderRadius,
            color: fill,
            side: border,
          ),
        );
        return Stack(
          fit: StackFit.passthrough,
          children: [backdrop, content],
        );
      case CardMode.liquidGlass:
        final backdrop = Positioned.fill(
          child: LiquidGlassGroup(
            shared: _cardGlassGroup,
            child: LiquidGlass(
              style: _cardLiquidGlassStyle(colorScheme),
              borderRadius: borderRadius,
              shadows: shadows,
            ),
          ),
        );
        return Stack(
          fit: StackFit.passthrough,
          children: [backdrop, content],
        );
    }
  }
}

class _AppCardGroup extends StatelessWidget {
  const _AppCardGroup({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mode = CardModeScope.of(context);
    if (mode == CardMode.original) {
      return child;
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final radius = AppRadius.all(AppCorner.listGroup);
    if (mode == CardMode.frosted) {
      return Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: _FrostedBackdrop(
              borderRadius: radius,
              color: Colors.transparent,
              side: BorderSide.none,
            ),
          ),
          DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: ShapeDecoration(
              shape: AppShape.all(
                AppCorner.listGroup,
              ).copyWith(side: _frostedBorderSide(colorScheme)),
            ),
            child: child,
          ),
        ],
      );
    }
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: LiquidGlassGroup(
            shared: _cardGlassGroup,
            child: LiquidGlass(
              style: _cardLiquidGlassStyle(colorScheme),
              borderRadius: radius,
            ),
          ),
        ),
        Theme(
          data: theme.copyWith(
            colorScheme: _transparentCardColorScheme(colorScheme),
          ),
          child: child,
        ),
      ],
    );
  }
}

class _FrostedBackdrop extends LeafRenderObjectWidget {
  const _FrostedBackdrop({
    required this.borderRadius,
    required this.color,
    required this.side,
  });

  final BorderRadius borderRadius;
  final Color color;
  final BorderSide side;

  @override
  _RenderFrostedBackdrop createRenderObject(BuildContext context) =>
      _RenderFrostedBackdrop(
        borderRadius: borderRadius,
        color: color,
        side: side,
        textDirection: Directionality.of(context),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderFrostedBackdrop renderObject,
  ) {
    renderObject
      ..borderRadius = borderRadius
      ..color = color
      ..side = side
      ..textDirection = Directionality.of(context);
  }
}

class _RenderFrostedBackdrop extends RenderBox {
  _RenderFrostedBackdrop({
    required BorderRadius borderRadius,
    required Color color,
    required BorderSide side,
    required TextDirection textDirection,
  }) : _borderRadius = borderRadius,
       _color = color,
       _side = side,
       _textDirection = textDirection;

  final _layer = LayerHandle<_FrostedBackdropLayer>();

  BorderRadius _borderRadius;
  set borderRadius(BorderRadius value) {
    if (_borderRadius == value) {
      return;
    }
    _borderRadius = value;
    markNeedsPaint();
  }

  Color _color;
  set color(Color value) {
    if (_color == value) {
      return;
    }
    _color = value;
    markNeedsPaint();
  }

  BorderSide _side;
  set side(BorderSide value) {
    if (_side == value) {
      return;
    }
    _side = value;
    markNeedsPaint();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) {
      return;
    }
    _textDirection = value;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) {
      _layer.layer = null;
      return;
    }
    final rect = offset & size;
    var layer = _layer.layer;
    if (layer == null || layer.canvasBounds != rect) {
      layer = _FrostedBackdropLayer(rect);
      _layer.layer = layer;
    }
    layer
      ..borderRadius = _borderRadius
      ..color = _color
      ..side = _side
      ..textDirection = _textDirection;
    context.addLayer(layer);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}

class _FrostedBackdropLayer extends PictureLayer {
  _FrostedBackdropLayer(super.canvasBounds);

  BorderRadius borderRadius = BorderRadius.zero;
  Color color = Colors.transparent;
  BorderSide side = BorderSide.none;
  TextDirection textDirection = TextDirection.ltr;

  ui.Image? _blurredClone;
  Size _lastBgSize = Size.zero;
  Matrix4? _lastToBg;
  BorderRadius? _lastBorderRadius;
  Color? _lastColor;
  BorderSide? _lastSide;
  TextDirection? _lastTextDirection;
  bool _hasBlurred = false;

  @override
  bool get alwaysNeedsAddToScene => true;

  @override
  void addToScene(ui.SceneBuilder builder) {
    _syncPicture();
    super.addToScene(builder);
  }

  @override
  void dispose() {
    _blurredClone?.dispose();
    _blurredClone = null;
    super.dispose();
  }

  (AppBackgroundLayer, Matrix4)? _findBackground() {
    var toBg = Matrix4.identity();
    for (var current = parent; current != null; current = current.parent) {
      if (current is AppBackgroundLayer) {
        return (current, toBg);
      }
      final transform = _layerTransform(current);
      if (transform != null) {
        toBg = transform.clone()..multiply(toBg);
      }
    }
    return null;
  }

  bool _sameStyle() =>
      _lastBorderRadius == borderRadius &&
      _lastColor == color &&
      _lastSide == side &&
      _lastTextDirection == textDirection;

  void _syncPicture() {
    final found = _findBackground();
    if (found == null) {
      if (picture != null && _sameStyle() && (_hasBlurred || _lastToBg == null)) {
        return;
      }
      _blurredClone?.dispose();
      _blurredClone = null;
      _lastToBg = null;
      _lastBgSize = Size.zero;
      _hasBlurred = false;
      _recordAndStore(blurred: null, bgSize: Size.zero, toBg: null);
      return;
    }
    final (bgLayer, toBg) = found;
    final bgSize = bgLayer.backgroundSize;
    final nextImage = bgLayer.blurredImage;
    final sameImage =
        (nextImage == null && _blurredClone == null) ||
        (nextImage != null &&
            _blurredClone != null &&
            _blurredClone!.isCloneOf(nextImage));
    if (picture != null &&
        sameImage &&
        _sameStyle() &&
        _lastBgSize == bgSize &&
        _matrixEquals(_lastToBg, toBg)) {
      return;
    }
    if (!sameImage) {
      _blurredClone?.dispose();
      _blurredClone = nextImage?.clone();
    }
    _lastBgSize = bgSize;
    _lastToBg = toBg;
    _hasBlurred = _blurredClone != null;
    _recordAndStore(blurred: _blurredClone, bgSize: bgSize, toBg: toBg);
  }

  void _recordAndStore({
    required ui.Image? blurred,
    required Size bgSize,
    required Matrix4? toBg,
  }) {
    _lastBorderRadius = borderRadius;
    _lastColor = color;
    _lastSide = side;
    _lastTextDirection = textDirection;
    final rect = canvasBounds;
    final rsuperellipse = borderRadius
        .resolve(textDirection)
        .toRSuperellipse(rect);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    if (blurred != null && !bgSize.isEmpty && toBg != null) {
      final fromBg = Matrix4.tryInvert(toBg);
      if (fromBg != null) {
        final imageSize = Size(
          blurred.width.toDouble(),
          blurred.height.toDouble(),
        );
        final fitted = applyBoxFit(BoxFit.cover, imageSize, bgSize);
        final srcRect = Alignment.topCenter.inscribe(
          fitted.source,
          Offset.zero & imageSize,
        );
        final dstRect = Alignment.topCenter.inscribe(
          fitted.destination,
          Offset.zero & bgSize,
        );
        canvas
          ..save()
          ..clipRSuperellipse(rsuperellipse)
          ..transform(fromBg.storage)
          ..drawImageRect(
            blurred,
            srcRect,
            dstRect,
            Paint()..filterQuality = FilterQuality.low,
          )
          ..restore();
      }
    }
    if (color.a > 0) {
      canvas.drawRSuperellipse(rsuperellipse, Paint()..color = color);
    }
    if (side.style != BorderStyle.none && side.width > 0) {
      AppShape.of(borderRadius)
          .copyWith(side: side)
          .paint(canvas, rect, textDirection: textDirection);
    }
    picture = recorder.endRecording();
  }
}

Matrix4? _layerTransform(ContainerLayer layer) {
  return switch (layer) {
    TransformLayer(:final transform?, :final offset) =>
      offset == Offset.zero
          ? transform
          : (Matrix4.translationValues(offset.dx, offset.dy, 0)
              ..multiply(transform)),
    OffsetLayer(:final offset) || LeaderLayer(:final offset) =>
      offset == Offset.zero
          ? null
          : Matrix4.translationValues(offset.dx, offset.dy, 0),
    FollowerLayer(:final firstChild?) => _appliedTransform(layer, firstChild),
    _ => null,
  };
}

Matrix4 _appliedTransform(ContainerLayer layer, Layer child) {
  final matrix = Matrix4.identity();
  layer.applyTransform(child, matrix);
  return matrix;
}

bool _matrixEquals(Matrix4? a, Matrix4? b) {
  if (identical(a, b)) {
    return true;
  }
  if (a == null || b == null) {
    return false;
  }
  final sa = a.storage;
  final sb = b.storage;
  for (var i = 0; i < 16; i++) {
    if (sa[i] != sb[i]) {
      return false;
    }
  }
  return true;
}

Widget generateGroup(Iterable<Widget> items) {
  final list = items.toList(growable: false);
  if (list.isEmpty) {
    return prism.generateGroup(list);
  }
  return _AppCardGroup(child: prism.generateGroup(list));
}

Widget generateSection({
  String? title,
  required Iterable<Widget> items,
  List<IconButtonData> actions = const [],
  String? footer,
  bool last = false,
}) {
  final list = items.toList(growable: false);
  if (list.isEmpty) {
    return prism.generateSection(
      title: title,
      items: list,
      actions: actions,
      footer: footer,
      last: last,
    );
  }
  return Column(
    children: [
      if (title != null)
        ListHeader(title: title, actions: actions)
      else
        const ListSectionGap(),
      generateGroup(list),
      if (footer != null) ListFooter(text: footer, last: last),
    ],
  );
}
