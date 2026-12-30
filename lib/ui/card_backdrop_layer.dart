import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_clash/ui/background.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart'
    hide generateGroup, generateSection, generateSliverSection;

const _liquidGlassRimWidth = 1.2;
const _liquidGlassHairlineWidth = 0.67;

List<double> _glassColorMatrix({
  required double saturation,
  required double brightness,
}) {
  const r = 0.2126;
  const g = 0.7152;
  const b = 0.0722;
  final inv = 1.0 - saturation;
  final sr = inv * r;
  final sg = inv * g;
  final sb = inv * b;
  return [
    (sr + saturation) * brightness, sg * brightness, sb * brightness, 0, 0,
    sr * brightness, (sg + saturation) * brightness, sb * brightness, 0, 0,
    sr * brightness, sg * brightness, (sb + saturation) * brightness, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

final _lightGlassFilter = ColorFilter.matrix(
  _glassColorMatrix(saturation: 1.35, brightness: 1.06),
);
final _darkGlassFilter = ColorFilter.matrix(
  _glassColorMatrix(saturation: 1.30, brightness: 1.16),
);

class CardBackdropSurface extends LeafRenderObjectWidget {
  const CardBackdropSurface({
    super.key,
    required this.borderRadius,
    required this.color,
    required this.side,
    required this.liquidGlass,
    required this.brightness,
    required this.shadows,
    this.drawTopEdge = true,
    this.drawBottomEdge = true,
  });

  final BorderRadius borderRadius;
  final Color color;
  final BorderSide side;
  final bool liquidGlass;
  final Brightness brightness;
  final List<BoxShadow> shadows;
  final bool drawTopEdge;
  final bool drawBottomEdge;

  @override
  _RenderCardBackdropSurface createRenderObject(BuildContext context) =>
      _RenderCardBackdropSurface(
        borderRadius: borderRadius,
        color: color,
        side: side,
        liquidGlass: liquidGlass,
        brightness: brightness,
        shadows: shadows,
        drawTopEdge: drawTopEdge,
        drawBottomEdge: drawBottomEdge,
        textDirection: Directionality.of(context),
      );

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderCardBackdropSurface renderObject,
  ) {
    renderObject
      ..borderRadius = borderRadius
      ..color = color
      ..side = side
      ..liquidGlass = liquidGlass
      ..brightness = brightness
      ..shadows = shadows
      ..drawTopEdge = drawTopEdge
      ..drawBottomEdge = drawBottomEdge
      ..textDirection = Directionality.of(context);
  }
}

class _RenderCardBackdropSurface extends RenderBox {
  _RenderCardBackdropSurface({
    required BorderRadius borderRadius,
    required Color color,
    required BorderSide side,
    required bool liquidGlass,
    required Brightness brightness,
    required List<BoxShadow> shadows,
    required bool drawTopEdge,
    required bool drawBottomEdge,
    required TextDirection textDirection,
  }) : _borderRadius = borderRadius,
       _color = color,
       _side = side,
       _liquidGlass = liquidGlass,
       _brightness = brightness,
       _shadows = shadows,
       _drawTopEdge = drawTopEdge,
       _drawBottomEdge = drawBottomEdge,
       _textDirection = textDirection;

  final _layer = LayerHandle<AppCardBackdropLayer>();

  BorderRadius _borderRadius;
  set borderRadius(BorderRadius value) {
    if (_borderRadius == value) return;
    _borderRadius = value;
    markNeedsPaint();
  }

  Color _color;
  set color(Color value) {
    if (_color == value) return;
    _color = value;
    markNeedsPaint();
  }

  BorderSide _side;
  set side(BorderSide value) {
    if (_side == value) return;
    _side = value;
    markNeedsPaint();
  }

  bool _liquidGlass;
  set liquidGlass(bool value) {
    if (_liquidGlass == value) return;
    _liquidGlass = value;
    markNeedsPaint();
  }

  Brightness _brightness;
  set brightness(Brightness value) {
    if (_brightness == value) return;
    _brightness = value;
    markNeedsPaint();
  }

  List<BoxShadow> _shadows;
  set shadows(List<BoxShadow> value) {
    if (listEquals(_shadows, value)) return;
    _shadows = value;
    markNeedsPaint();
  }

  bool _drawTopEdge;
  set drawTopEdge(bool value) {
    if (_drawTopEdge == value) return;
    _drawTopEdge = value;
    markNeedsPaint();
  }

  bool _drawBottomEdge;
  set drawBottomEdge(bool value) {
    if (_drawBottomEdge == value) return;
    _drawBottomEdge = value;
    markNeedsPaint();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (_textDirection == value) return;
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
      layer = AppCardBackdropLayer(rect);
      _layer.layer = layer;
    }
    layer
      ..borderRadius = _borderRadius
      ..color = _color
      ..side = _side
      ..liquidGlass = _liquidGlass
      ..brightness = _brightness
      ..shadows = _shadows
      ..drawTopEdge = _drawTopEdge
      ..drawBottomEdge = _drawBottomEdge
      ..textDirection = _textDirection;
    context.addLayer(layer);
  }

  @override
  void dispose() {
    _layer.layer = null;
    super.dispose();
  }
}

class AppCardBackdropLayer extends PictureLayer {
  AppCardBackdropLayer(super.canvasBounds);

  BorderRadius borderRadius = BorderRadius.zero;
  Color color = Colors.transparent;
  BorderSide side = BorderSide.none;
  bool liquidGlass = false;
  Brightness brightness = Brightness.light;
  List<BoxShadow> shadows = const [];
  bool drawTopEdge = true;
  bool drawBottomEdge = true;
  TextDirection textDirection = TextDirection.ltr;

  ui.Image? _blurredClone;
  Size _lastBgSize = Size.zero;
  Matrix4? _lastToBg;
  BorderRadius? _lastBorderRadius;
  Color? _lastColor;
  BorderSide? _lastSide;
  bool? _lastLiquidGlass;
  Brightness? _lastBrightness;
  List<BoxShadow> _lastShadows = const [];
  bool? _lastDrawTopEdge;
  bool? _lastDrawBottomEdge;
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
      _lastLiquidGlass == liquidGlass &&
      _lastBrightness == brightness &&
      listEquals(_lastShadows, shadows) &&
      _lastDrawTopEdge == drawTopEdge &&
      _lastDrawBottomEdge == drawBottomEdge &&
      _lastTextDirection == textDirection;

  void _syncPicture() {
    final found = _findBackground();
    if (found == null) {
      if (picture != null &&
          _sameStyle() &&
          (_hasBlurred || _lastToBg == null)) {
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
    _lastLiquidGlass = liquidGlass;
    _lastBrightness = brightness;
    _lastShadows = List.of(shadows, growable: false);
    _lastDrawTopEdge = drawTopEdge;
    _lastDrawBottomEdge = drawBottomEdge;
    _lastTextDirection = textDirection;
    final rect = canvasBounds;
    final resolvedRadius = borderRadius.resolve(textDirection);
    final rsuperellipse = resolvedRadius.toRSuperellipse(rect);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    if (shadows.isNotEmpty) {
      _paintOuterShadows(canvas, rect, resolvedRadius, rsuperellipse);
    }
    final hasBackdrop = blurred != null && !bgSize.isEmpty && toBg != null;
    if (hasBackdrop) {
      _paintWallpaperSlice(canvas, blurred, bgSize, toBg, rsuperellipse);
    }
    if (color.a > 0) {
      final fillColor = hasBackdrop ? color : color.withValues(alpha: 1.0);
      canvas.drawRSuperellipse(rsuperellipse, Paint()..color = fillColor);
    }
    if (hasBackdrop && liquidGlass) {
      _paintLiquidGlassFinish(canvas, rect, rsuperellipse);
    } else if (hasBackdrop && side.style != BorderStyle.none && side.width > 0) {
      _paintEdges(canvas, rect, () {
        AppShape.of(borderRadius)
            .copyWith(side: side)
            .paint(canvas, rect, textDirection: textDirection);
      });
    }
    picture = recorder.endRecording();
  }

  void _paintEdges(Canvas canvas, Rect rect, VoidCallback paintStroke) {
    if (drawTopEdge && drawBottomEdge) {
      paintStroke();
      return;
    }
    final pad = math.max(side.width, _liquidGlassRimWidth) + 1.0;
    final clipRect = Rect.fromLTRB(
      rect.left - pad,
      drawTopEdge ? rect.top - pad : rect.top + pad,
      rect.right + pad,
      drawBottomEdge ? rect.bottom + pad : rect.bottom - pad,
    );
    if (clipRect.isEmpty) return;
    canvas
      ..save()
      ..clipRect(clipRect);
    paintStroke();
    canvas.restore();
  }

  void _paintOuterShadows(
    Canvas canvas,
    Rect rect,
    BorderRadius resolvedRadius,
    RSuperellipse rsuperellipse,
  ) {
    final reach = shadows.fold(
      0.0,
      (acc, shadow) => math.max(
        acc,
        shadow.offset.distance + shadow.spreadRadius + shadow.blurRadius * 2,
      ),
    );
    final cutout = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(reach))
      ..addRSuperellipse(rsuperellipse);
    canvas
      ..save()
      ..clipPath(cutout);
    for (final shadow in shadows) {
      canvas.drawRSuperellipse(
        resolvedRadius.toRSuperellipse(
          rect.shift(shadow.offset).inflate(shadow.spreadRadius),
        ),
        shadow.toPaint(),
      );
    }
    canvas.restore();
  }

  void _paintWallpaperSlice(
    Canvas canvas,
    ui.Image blurred,
    Size bgSize,
    Matrix4 toBg,
    RSuperellipse rsuperellipse,
  ) {
    final fromBg = Matrix4.tryInvert(toBg);
    if (fromBg == null) {
      return;
    }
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
    final paint = Paint()..filterQuality = FilterQuality.low;
    if (liquidGlass) {
      paint.colorFilter = brightness == Brightness.dark
          ? _darkGlassFilter
          : _lightGlassFilter;
    }
    canvas
      ..save()
      ..clipRSuperellipse(rsuperellipse)
      ..transform(fromBg.storage)
      ..drawImageRect(blurred, srcRect, dstRect, paint)
      ..restore();
  }

  void _paintLiquidGlassFinish(
    Canvas canvas,
    Rect rect,
    RSuperellipse rsuperellipse,
  ) {
    final dark = brightness == Brightness.dark;
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: dark ? 0.10 : 0.24),
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: dark ? 0.04 : 0.10),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawRSuperellipse(rsuperellipse, sheen);
    _paintEdges(canvas, rect, () {
      final rimAlpha = dark ? 0.28 : 0.62;
      final rim = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _liquidGlassRimWidth
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: rimAlpha),
            Colors.white.withValues(alpha: rimAlpha * 0.18),
            Colors.white.withValues(alpha: rimAlpha * 0.55),
          ],
        ).createShader(rect);
      canvas.drawRSuperellipse(rsuperellipse, rim);
      if (!dark) {
        final hairline = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _liquidGlassHairlineWidth
          ..color = Colors.black.withValues(alpha: 0.09);
        canvas.drawRSuperellipse(rsuperellipse, hairline);
      }
    });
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
