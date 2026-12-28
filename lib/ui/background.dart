import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

const appBackgroundAsset = 'assets/images/background.jpg';

const _blurredWallpaperMaxWidth = 512;
const _blurredWallpaperSigma = 6.0;

final _blurredWallpaperCache = _BlurredWallpaperCache();

class _BlurredWallpaperCache {
  final _listeners = <VoidCallback>{};
  ImageStream? _stream;
  ImageStreamListener? _streamListener;
  ui.Image? _source;
  Color? _veilColor;
  ui.Image? _baked;
  bool _notifyScheduled = false;

  ui.Image? get image => _baked;

  void addListener(VoidCallback listener) => _listeners.add(listener);

  void removeListener(VoidCallback listener) => _listeners.remove(listener);

  void _notify() {
    if (_listeners.isEmpty) {
      return;
    }
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      if (_notifyScheduled) {
        return;
      }
      _notifyScheduled = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _notifyScheduled = false;
        for (final listener in List.of(_listeners)) {
          listener();
        }
      });
      return;
    }
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }

  void ensureLoaded(ImageConfiguration configuration, Color veilColor) {
    if (_veilColor != veilColor) {
      _veilColor = veilColor;
      final source = _source;
      if (source != null) {
        _bake(source, veilColor);
      }
    }
    if (_stream != null) {
      return;
    }
    final stream = const AssetImage(appBackgroundAsset).resolve(configuration);
    _stream = stream;
    _streamListener = ImageStreamListener(
      (info, _) {
        final next = info.image;
        final current = _source;
        if (current != null && current.isCloneOf(next)) {
          return;
        }
        final cloned = next.clone();
        _source = cloned;
        current?.dispose();
        final veil = _veilColor;
        if (veil != null) {
          _bake(cloned, veil);
        }
      },
      onError: (_, _) {
        final failedStream = _stream;
        final failedListener = _streamListener;
        _stream = null;
        _streamListener = null;
        if (failedStream != null && failedListener != null) {
          failedStream.removeListener(failedListener);
        }
      },
    );
    stream.addListener(_streamListener!);
  }

  void _bake(ui.Image source, Color veilColor) {
    final scale = source.width > _blurredWallpaperMaxWidth
        ? _blurredWallpaperMaxWidth / source.width
        : 1.0;
    final width = math.max(1, (source.width * scale).round());
    final height = math.max(1, (source.height * scale).round());
    final rect = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..saveLayer(
        rect,
        Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: _blurredWallpaperSigma,
            sigmaY: _blurredWallpaperSigma,
            tileMode: TileMode.clamp,
          ),
      )
      ..drawImageRect(
        source,
        Rect.fromLTWH(0, 0, source.width.toDouble(), source.height.toDouble()),
        rect,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..drawRect(rect, Paint()..color = veilColor)
      ..restore();
    final picture = recorder.endRecording();
    final ui.Image image;
    try {
      image = picture.toImageSync(width, height);
    } finally {
      picture.dispose();
    }
    final previous = _baked;
    _baked = image;
    previous?.dispose();
    _notify();
  }
}

class AppBackgroundLayer extends OffsetLayer {
  Size backgroundSize = Size.zero;
  ui.Image? blurredImage;
}

class _AppBackgroundScope extends InheritedWidget {
  const _AppBackgroundScope({required this.route, required super.child});

  final ModalRoute<Object?>? route;

  static _AppBackgroundScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AppBackgroundScope>();

  @override
  bool updateShouldNotify(_AppBackgroundScope oldWidget) =>
      !identical(route, oldWidget.route);
}

class AppBackground extends StatelessWidget {
  const AppBackground({
    super.key,
    this.opaque = false,
    required this.child,
  });

  final bool opaque;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ancestor = _AppBackgroundScope.maybeOf(context);
    final route = ModalRoute.of(context);
    if (!opaque &&
        ancestor != null &&
        (identical(route, ancestor.route) || (route != null && route.isFirst))) {
      return child;
    }
    return _AppBackgroundScope(
      route: route,
      child: _AppBackgroundSurface(child: child),
    );
  }
}

class _AppBackgroundSurface extends StatefulWidget {
  const _AppBackgroundSurface({required this.child});

  final Widget child;

  @override
  State<_AppBackgroundSurface> createState() => _AppBackgroundSurfaceState();
}

class _AppBackgroundSurfaceState extends State<_AppBackgroundSurface> {
  @override
  void initState() {
    super.initState();
    _blurredWallpaperCache.addListener(_handleCacheChanged);
  }

  @override
  void dispose() {
    _blurredWallpaperCache.removeListener(_handleCacheChanged);
    super.dispose();
  }

  void _handleCacheChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final dark = colorScheme.brightness == Brightness.dark;
    final veilAlpha = dark ? 0.54 : 0.42;
    final veilColor = colorScheme.surface.withValues(alpha: veilAlpha);
    _blurredWallpaperCache.ensureLoaded(
      createLocalImageConfiguration(context),
      veilColor,
    );
    return _AppBackgroundHost(
      blurredImage: _blurredWallpaperCache.image,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: IgnorePointer(
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(color: veilColor),
                  child: Image.asset(
                    appBackgroundAsset,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    filterQuality: FilterQuality.medium,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _AppBackgroundHost extends SingleChildRenderObjectWidget {
  const _AppBackgroundHost({
    required this.blurredImage,
    required super.child,
  });

  final ui.Image? blurredImage;

  @override
  _RenderAppBackgroundHost createRenderObject(BuildContext context) =>
      _RenderAppBackgroundHost(blurredImage: blurredImage);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderAppBackgroundHost renderObject,
  ) {
    renderObject.blurredImage = blurredImage;
  }
}

class _RenderAppBackgroundHost extends RenderProxyBox {
  _RenderAppBackgroundHost({required ui.Image? blurredImage})
    : _blurredClone = blurredImage?.clone();

  final _layer = LayerHandle<AppBackgroundLayer>();
  ui.Image? _blurredClone;

  set blurredImage(ui.Image? value) {
    final current = _blurredClone;
    if (current == null && value == null) {
      return;
    }
    if (current != null && value != null && current.isCloneOf(value)) {
      return;
    }
    _blurredClone = value?.clone();
    current?.dispose();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final layer = _layer.layer ??= AppBackgroundLayer();
    layer
      ..offset = offset
      ..backgroundSize = size
      ..blurredImage = _blurredClone;
    context.pushLayer(layer, super.paint, Offset.zero);
  }

  @override
  void dispose() {
    _layer.layer?.blurredImage = null;
    _layer.layer = null;
    _blurredClone?.dispose();
    _blurredClone = null;
    super.dispose();
  }
}
