import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';

enum ThemePreset {
  ultra,
  balanced,
  eco;

  (LiquidGlassMode, CardMode) get settings => switch (this) {
    ThemePreset.ultra => (LiquidGlassMode.ultra, CardMode.liquidGlass),
    ThemePreset.balanced => (LiquidGlassMode.standard, CardMode.frosted),
    ThemePreset.eco => (LiquidGlassMode.none, CardMode.original),
  };

  Glyph get glyph => switch (this) {
    ThemePreset.ultra => AppGlyphs.liquidGlass,
    ThemePreset.balanced => AppGlyphs.layers,
    ThemePreset.eco => AppGlyphs.bolt,
  };

  String label(BuildContext context) {
    final l10n = context.appLocalizations;
    return switch (this) {
      ThemePreset.ultra => l10n.ultra,
      ThemePreset.balanced => l10n.themePresetBalanced,
      ThemePreset.eco => l10n.themePresetEco,
    };
  }

  String description(BuildContext context) {
    final l10n = context.appLocalizations;
    return switch (this) {
      ThemePreset.ultra =>
        '${l10n.liquidGlass} ${l10n.ultra} · ${l10n.liquidGlass}',
      ThemePreset.balanced =>
        '${l10n.liquidGlass} ${l10n.standard} · ${l10n.cardModeFrosted}',
      ThemePreset.eco => '${l10n.liquidGlass} ${l10n.none} · ${l10n.cardModeOriginal}',
    };
  }
}

Future<void> showThemePresetDialog(BuildContext context) {
  return dialogs.showCommonDialog<void>(
    context: context,
    child: const _ThemePresetDialog(),
  );
}

class _ThemePresetDialog extends ConsumerWidget {
  const _ThemePresetDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.appLocalizations;
    final selected = ref.watch(
      themeSettingProvider.select(
        (state) => themePresetOf(state.liquidGlass, state.cardMode),
      ),
    );
    final colorScheme = context.colorScheme;
    return AlertDialog(
      title: l10n.theme,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          for (final item in ThemePreset.values)
            _ThemePresetOption(
              preset: item,
              selected: item == selected,
              colorScheme: colorScheme,
              onTap: () {
                applyThemePreset(ref, item);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    );
  }
}

class _ThemePresetOption extends StatelessWidget {
  const _ThemePresetOption({
    required this.preset,
    required this.selected,
    required this.colorScheme,
    required this.onTap,
  });

  final ThemePreset preset;
  final bool selected;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fill = selected
        ? colorScheme.primaryContainer
        : SurfaceLevel.block.colorOf(colorScheme);
    final titleColor = selected
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;
    final subtitleColor = selected
        ? colorScheme.onPrimaryContainer.withValues(alpha: 0.78)
        : colorScheme.onSurfaceVariant;
    return PressSurface(
      fill: fill,
      shape: AppShape.all(AppCorner.lg),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onPressed: onTap,
      selected: selected,
      child: Row(
        spacing: 12,
        children: [
          GlyphIcon(
            preset.glyph,
            size: 20,
            color: selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  preset.label(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.subheadline
                      .of(context, emphasized: true)
                      .copyWith(color: titleColor),
                ),
                Text(
                  preset.description(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.caption1
                      .of(context)
                      .copyWith(color: subtitleColor),
                ),
              ],
            ),
          ),
          if (selected)
            GlyphIcon(
              AppGlyphs.check,
              size: 18,
              color: colorScheme.primary,
            ),
        ],
      ),
    );
  }
}

ThemePreset? themePresetOf(LiquidGlassMode liquidGlass, CardMode cardMode) {
  for (final preset in ThemePreset.values) {
    final (glass, card) = preset.settings;
    if (liquidGlass == glass && cardMode == card) {
      return preset;
    }
  }
  return null;
}

void applyThemePreset(WidgetRef ref, ThemePreset preset) {
  final (liquidGlass, cardMode) = preset.settings;
  final current = ref.read(themeSettingProvider);
  if (current.liquidGlass == liquidGlass && current.cardMode == cardMode) {
    return;
  }
  ref
      .read(themeSettingProvider.notifier)
      .update(
        (state) => state.copyWith(liquidGlass: liquidGlass, cardMode: cardMode),
      );
}

class ThemePresetCard extends ConsumerWidget {
  const ThemePresetCard({super.key});

  static const _outer = 26.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(
      themeSettingProvider.select(
        (state) => themePresetOf(state.liquidGlass, state.cardMode),
      ),
    );
    final tone = DashboardColors.of(context).tone;
    final style = AppTextStyle.footnote.of(context, emphasized: true);
    final title = context.appLocalizations.theme;
    return DashboardCard(
      semanticLabel: title,
      child: Column(
        children: [
          DashboardCardHeader(glyph: AppGlyphs.palette, title: title),
          const SizedBox(height: 12),
          ConnectedButtonGroup(
            children: [
              for (final (index, item) in ThemePreset.values.indexed)
                Expanded(
                  child: ConnectedButton(
                    selected: item == selected,
                    first: index == 0,
                    last: index == ThemePreset.values.length - 1,
                    outer: _outer,
                    inner: 12,
                    background: tone,
                    semanticLabel: item.label(context),
                    onTap: () => applyThemePreset(ref, item),
                    builder: (foreground) => SizedBox(
                      height: 52,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 2,
                        children: [
                          GlyphIcon(item.glyph, size: 18, color: foreground),
                          Text(
                            item.label(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style.copyWith(color: foreground),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class ThemePresetBar extends ConsumerWidget {
  const ThemePresetBar({super.key});

  static const _inset = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final density = DashboardDensityScope.of(context);
    final selected = ref.watch(
      themeSettingProvider.select(
        (state) => themePresetOf(state.liquidGlass, state.cardMode),
      ),
    );
    final title = context.appLocalizations.theme;
    final outer = dashboardCardRadius(density) - _inset;
    final style = AppTextStyle.subheadline.of(context, emphasized: true);
    return DashboardCard(
      semanticLabel: title,
      padding: EdgeInsetsDirectional.fromSTEB(
        dashboardCardPadding(density).left,
        _inset,
        _inset,
        _inset,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          spacing: 16,
          children: [
            GlyphIcon(
              AppGlyphs.palette,
              size: 18,
              color: context.colorScheme.onSurfaceVariant,
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth / 4),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DashboardText.cardTitle(context),
              ),
            ),
            Expanded(
              child: ConnectedButtonGroup(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (index, item) in ThemePreset.values.indexed)
                    Expanded(
                      child: ConnectedButton(
                        selected: item == selected,
                        first: index == 0,
                        last: index == ThemePreset.values.length - 1,
                        outer: outer,
                        inner: 10,
                        background: DashboardColors.of(context).tone,
                        semanticLabel: item.label(context),
                        onTap: () => applyThemePreset(ref, item),
                        builder: (foreground) => Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 6,
                          children: [
                            GlyphIcon(item.glyph, size: 18, color: foreground),
                            Flexible(
                              child: Text(
                                item.label(context),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: style.copyWith(color: foreground),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
