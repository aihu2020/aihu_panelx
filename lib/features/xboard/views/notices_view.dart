import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../xboard_models.dart';
import '../xboard_providers.dart';
import '../xboard_strings.dart';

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
    return Card(
      radius: AppCorner.lg,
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
    final body = stripHtmlTags(notice.content);
    final date = notice.displayDate?.show;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(colorScheme),
        shape: AppShape.all(AppCorner.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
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
                      .copyWith(color: colorScheme.onSurfaceVariant),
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
          if (body.isNotEmpty)
            SelectableText(
              body,
              style: AppTextStyle.subheadline
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
