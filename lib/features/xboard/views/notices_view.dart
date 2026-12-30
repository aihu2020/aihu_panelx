import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../xboard_models.dart';
import '../xboard_providers.dart';
import '../xboard_strings.dart';
import 'markdown_view.dart';

class XboardNoticeBanner extends ConsumerWidget {
  const XboardNoticeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(
      xboardAuthProvider.select((state) => state.notices),
    );
    if (notices.isEmpty) {
      return const SizedBox.shrink();
    }
    final latest = notices.first;
    final strings = XboardStrings.of(context);
    final colorScheme = context.colorScheme;
    final mode = effectiveCardModeOf(context);
    final card = Card(
      radius: AppCorner.lg,
      fill: mode == CardMode.original ? null : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onPressed: () {
        unawaited(BaseNavigator.push(context, const XboardNoticesView()));
      },
      child: Row(
        spacing: 12,
        children: [
          DecoratedBox(
            decoration: ShapeDecoration(
              color: colorScheme.primaryContainer,
              shape: AppShape.all(AppCorner.sm),
            ),
            child: SizedBox.square(
              dimension: 34,
              child: Center(
                child: GlyphIcon(
                  AppGlyphs.info,
                  size: 18,
                  color: colorScheme.primary,
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                Text(
                  strings.latestNotice,
                  maxLines: 1,
                  style: AppTextStyle.caption1
                      .of(context, emphasized: true)
                      .copyWith(color: colorScheme.primary),
                ),
                Text(
                  latest.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.subheadline
                      .of(context, emphasized: true)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ],
            ),
          ),
          GlyphIcon(
            AppGlyphs.chevronForward,
            size: 18,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
    if (mode == CardMode.original) {
      return card;
    }
    return AppCardBackdrop(
      borderRadius: AppRadius.all(AppCorner.lg),
      child: card,
    );
  }
}

class XboardNoticesView extends ConsumerWidget {
  const XboardNoticesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = XboardStrings.of(context);
    final notices = ref.watch(
      xboardAuthProvider.select((state) => state.notices),
    );
    final colorScheme = context.colorScheme;
    return Scaffold(
      title: strings.notices,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: strings.refresh,
          onPressed: () {
            unawaited(ref.read(xboardAuthProvider.notifier).refreshAll());
          },
        ),
      ],
      body: notices.isEmpty
          ? Center(
              child: Text(
                strings.noNotices,
                style: AppTextStyle.body
                    .of(context)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            )
          : ListView(
              padding: context.listInsets.page().copyWith(
                top: context.contentTopPadding,
                bottom: 24 + context.bottomInset,
              ),
              children: [
                for (final notice in notices) ...[
                  _NoticeCard(notice: notice),
                  const SizedBox(height: 12),
                ],
              ],
            ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice});

  final XboardNotice notice;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final date = notice.displayDate?.show;
    final rawImgUrl = notice.imgUrl?.trim();
    final bgUrl = rawImgUrl != null && rawImgUrl.isNotEmpty ? rawImgUrl : null;
    final dateColor = bgUrl != null
        ? colorScheme.onSurface.withValues(alpha: 0.78)
        : colorScheme.onSurfaceVariant;
    final body = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: Text(
                  notice.title,
                  style: AppTextStyle.headline
                      .of(context, emphasized: true)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
              if (date != null)
                Text(
                  date,
                  style: AppTextStyle.caption1
                      .of(context)
                      .copyWith(color: dateColor),
                ),
            ],
          ),
          if (notice.tags.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in notice.tags) Chip(label: tag),
              ],
            ),
          if (notice.content.trim().isNotEmpty)
            XboardMarkdownView(data: notice.content),
        ],
      ),
    );
    return AppCardBackdrop(
      borderRadius: AppRadius.all(AppCorner.lg),
      clipBehavior: Clip.antiAlias,
      child: bgUrl != null
          ? Stack(
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(child: _NoticeBackgroundImage(url: bgUrl)),
                body,
              ],
            )
          : body,
    );
  }
}

class _NoticeBackgroundImage extends StatelessWidget {
  const _NoticeBackgroundImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final surface = SurfaceLevel.card.colorOf(colorScheme);
    return IgnorePointer(
      child: Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
        frameBuilder: (_, child, frame, wasSynchronouslyLoaded) {
          if (frame == null && !wasSynchronouslyLoaded) {
            return const SizedBox.shrink();
          }
          return Stack(
            fit: StackFit.expand,
            children: [
              Opacity(opacity: isDark ? 0.40 : 0.38, child: child),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      surface.withValues(alpha: isDark ? 0.30 : 0.25),
                      surface.withValues(alpha: isDark ? 0.50 : 0.45),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
