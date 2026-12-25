import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart'
    hide generateGroup, generateSection;
import 'package:prism_ui/prism_ui.dart'
    as prism
    show generateGroup, generateSection;

enum CardMode { frosted, original, liquidGlass }

const _frostedCardOpacity = 0.70;
const _liquidGlassCardOpacity = 0.52;
const _frostedBlurSigma = 16.0;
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
          child: ClipRSuperellipse(
            borderRadius: borderRadius,
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: _frostedBlurSigma,
                sigmaY: _frostedBlurSigma,
              ),
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: fill,
                  shape: shape.copyWith(side: border),
                ),
              ),
            ),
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
      return DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(
          shape: AppShape.all(
            AppCorner.listGroup,
          ).copyWith(side: _frostedBorderSide(colorScheme)),
        ),
        child: ClipRSuperellipse(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: _frostedBlurSigma,
              sigmaY: _frostedBlurSigma,
            ),
            child: child,
          ),
        ),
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
