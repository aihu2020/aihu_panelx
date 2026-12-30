import 'package:fl_clash/ui/card_backdrop_layer.dart';
import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart'
    hide generateGroup, generateSection, generateSliverSection;
import 'package:prism_ui/prism_ui.dart'
    as prism
    show generateGroup, generateSection;

export 'card_backdrop_layer.dart' show AppCardBackdropLayer;

enum CardMode { frosted, original, liquidGlass }

const _frostedCardOpacity = 0.70;
const _liquidGlassCardOpacity = 0.48;

class CardModeScope extends InheritedWidget {
  const CardModeScope({super.key, required this.mode, required super.child});

  final CardMode mode;

  static CardMode of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CardModeScope>()?.mode ??
      CardMode.frosted;

  @override
  bool updateShouldNotify(CardModeScope oldWidget) => mode != oldWidget.mode;
}

/// Modal sheets paint over their own opaque surface, so cards inside them
/// stay opaque instead of sampling wallpaper hidden behind the sheet.
CardMode effectiveCardModeOf(BuildContext context) {
  if (ScaffoldSurface.of(context).isModal) {
    return CardMode.original;
  }
  return CardModeScope.of(context);
}

ColorScheme applyCardModeColorScheme(ColorScheme scheme, CardMode mode) =>
    scheme;

ColorScheme _transparentCardColorScheme(ColorScheme scheme) {
  return scheme.brightness == Brightness.dark
      ? scheme.copyWith(surfaceContainer: Colors.transparent)
      : scheme.copyWith(surfaceBright: Colors.transparent);
}

BorderSide frostedCardBorderSide(ColorScheme colorScheme) {
  final dark = colorScheme.brightness == Brightness.dark;
  return BorderSide(
    color: Colors.white.withValues(alpha: dark ? 0.12 : 0.42),
    width: 0.75,
  );
}

Color cardBackdropFill(ColorScheme colorScheme, CardMode mode) {
  final base = SurfaceLevel.card.colorOf(colorScheme);
  return switch (mode) {
    CardMode.original => base,
    CardMode.frosted => base.withValues(alpha: _frostedCardOpacity),
    CardMode.liquidGlass => base.withValues(alpha: _liquidGlassCardOpacity),
  };
}

class AppCardBackdrop extends StatelessWidget {
  const AppCardBackdrop({
    super.key,
    required this.borderRadius,
    this.padding,
    this.clipBehavior = Clip.none,
    this.side = BorderSide.none,
    this.shadows = const [],
    this.drawTopEdge = true,
    this.drawBottomEdge = true,
    required this.child,
  });

  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final Clip clipBehavior;
  final BorderSide side;
  final List<BoxShadow> shadows;
  final bool drawTopEdge;
  final bool drawBottomEdge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mode = effectiveCardModeOf(context);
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
    if (mode == CardMode.original) {
      return Container(
        decoration: ShapeDecoration(
          color: SurfaceLevel.card.colorOf(colorScheme),
          shape: shape,
          shadows: shadows.isEmpty ? null : shadows,
        ),
        child: content,
      );
    }
    final isGlass = mode == CardMode.liquidGlass;
    final border = !isGlass && side == BorderSide.none
        ? frostedCardBorderSide(colorScheme)
        : BorderSide.none;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: CardBackdropSurface(
            borderRadius: borderRadius,
            color: cardBackdropFill(colorScheme, mode),
            side: border,
            liquidGlass: isGlass,
            brightness: colorScheme.brightness,
            shadows: isGlass ? shadows : const [],
            drawTopEdge: drawTopEdge,
            drawBottomEdge: drawBottomEdge,
          ),
        ),
        RepaintBoundary(child: content),
      ],
    );
  }
}

class AppListItemBackdrop extends StatelessWidget {
  const AppListItemBackdrop({
    super.key,
    required this.position,
    required this.child,
  });

  final ItemPosition? position;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mode = effectiveCardModeOf(context);
    if (mode == CardMode.original) {
      return child;
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isStart =
        position == null ||
        position == ItemPosition.start ||
        position == ItemPosition.startAndEnd;
    final isEnd =
        position == null ||
        position == ItemPosition.end ||
        position == ItemPosition.startAndEnd;
    final isGlass = mode == CardMode.liquidGlass;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: CardBackdropSurface(
            borderRadius: listItemRadiusOf(position),
            color: cardBackdropFill(colorScheme, mode),
            side: isGlass
                ? BorderSide.none
                : frostedCardBorderSide(colorScheme),
            liquidGlass: isGlass,
            brightness: colorScheme.brightness,
            shadows: const [],
            drawTopEdge: isStart,
            drawBottomEdge: isEnd,
          ),
        ),
        RepaintBoundary(
          child: Theme(
            data: theme.copyWith(
              colorScheme: _transparentCardColorScheme(colorScheme),
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}

class _AppCardGroup extends StatelessWidget {
  const _AppCardGroup({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mode = effectiveCardModeOf(context);
    if (mode == CardMode.original) {
      return child;
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final radius = AppRadius.all(AppCorner.listGroup);
    final isGlass = mode == CardMode.liquidGlass;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: CardBackdropSurface(
            borderRadius: radius,
            color: cardBackdropFill(colorScheme, mode),
            side: isGlass
                ? BorderSide.none
                : frostedCardBorderSide(colorScheme),
            liquidGlass: isGlass,
            brightness: colorScheme.brightness,
            shadows: const [],
          ),
        ),
        RepaintBoundary(
          child: Theme(
            data: theme.copyWith(
              colorScheme: _transparentCardColorScheme(colorScheme),
            ),
            child: child,
          ),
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

Widget generateSliverSection<T>({
  String? title,
  required List<T> items,
  required Widget Function(T item) itemBuilder,
  Widget? trailing,
  List<IconButtonData> actions = const [],
  String? footer,
  bool last = false,
  bool addAutomaticKeepAlives = true,
}) {
  if (items.isEmpty) {
    return const SliverToBoxAdapter();
  }
  return SliverMainAxisGroup(
    slivers: [
      if (title != null)
        SliverToBoxAdapter(
          child: ListHeader(title: title, actions: actions, trailing: trailing),
        )
      else
        const SliverToBoxAdapter(child: ListSectionGap()),
      SliverPrismList(
        itemCount: items.length,
        addAutomaticKeepAlives: addAutomaticKeepAlives,
        itemBuilder: (_, index) {
          final position = ItemPosition.get(index, items.length);
          return ItemPositionProvider(
            position: position,
            child: AppListItemBackdrop(
              position: position,
              child: itemBuilder(items[index]),
            ),
          );
        },
      ),
      if (footer != null)
        SliverToBoxAdapter(
          child: ListFooter(text: footer, last: last),
        ),
    ],
  );
}
