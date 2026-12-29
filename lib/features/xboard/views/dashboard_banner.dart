import 'dart:async';
import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../xboard_models.dart';
import '../xboard_providers.dart';
import '../xboard_strings.dart';
import 'cdk_dialog.dart';
import 'notices_view.dart';

class XboardDashboardAlerts extends ConsumerWidget {
  const XboardDashboardAlerts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sub = ref.watch(
      xboardAuthProvider.select(
        (state) => state.isLoggedIn ? state.subscribeInfo : null,
      ),
    );
    if (sub == null || !sub.hasActivePlan) {
      return const SizedBox.shrink();
    }
    final strings = XboardStrings.of(context);
    final now = DateTime.now();
    final alerts = <Widget>[];
    if (sub.isExpiringSoon(now)) {
      final remaining = sub.remainingTime(now)!;
      final urgent = remaining <= const Duration(days: 2);
      final message = remaining.inHours < 24
          ? strings.planExpireSoonHours(math.max(1, remaining.inHours))
          : strings.planExpireSoonDays(sub.remainingDays(now)!);
      alerts.add(
        _DashboardAlertTile(
          glyph: AppGlyphs.clock,
          message: message,
          urgent: urgent,
          actionLabel: strings.renewNow,
          onAction: () {
            ref
                .read(currentPageLabelProvider.notifier)
                .toPage(PageLabel.profiles);
          },
        ),
      );
    }
    if (sub.isLowTraffic) {
      final exhausted = sub.remainingBytes <= 0;
      final urgent = exhausted || sub.remainingRatio <= 0.05;
      final percent = (sub.remainingRatio * 100).clamp(0, 100).round();
      final message = exhausted
          ? strings.trafficExhaustedWarning
          : strings.trafficLowWarning(sub.remainingBytes.traffic.show, percent);
      alerts.add(
        _DashboardAlertTile(
          glyph: AppGlyphs.dataUsage,
          message: message,
          urgent: urgent,
          actionLabel: strings.renewNow,
          onAction: () {
            ref
                .read(currentPageLabelProvider.notifier)
                .toPage(PageLabel.profiles);
          },
        ),
      );
    }
    if (alerts.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: alerts,
    );
  }
}

class _DashboardAlertTile extends StatelessWidget {
  const _DashboardAlertTile({
    required this.glyph,
    required this.message,
    required this.urgent,
    required this.actionLabel,
    required this.onAction,
  });

  final Glyph glyph;
  final String message;
  final bool urgent;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final fill = urgent
        ? colorScheme.errorContainer
        : colorScheme.warningContainer;
    final foreground = urgent
        ? colorScheme.onErrorContainer
        : colorScheme.onWarningContainer;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: fill,
        shape: AppShape.all(AppCorner.md),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          spacing: 10,
          children: [
            GlyphIcon(glyph, size: 18, color: foreground),
            Expanded(
              child: Text(
                message,
                style: AppTextStyle.footnote
                    .of(context, emphasized: true)
                    .copyWith(color: foreground),
              ),
            ),
            TextButton(
              onPressed: onAction,
              style: ButtonStyle.from(
                foregroundColor: foreground,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
              ),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

class XboardDashboardHeader extends ConsumerWidget {
  const XboardDashboardHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(xboardAuthProvider);
    if (!auth.isLoggedIn) {
      return const SizedBox.shrink();
    }
    final strings = XboardStrings.of(context);
    final sub = auth.subscribeInfo;
    final hasPlan = sub?.hasActivePlan ?? false;
    final colorScheme = context.colorScheme;
    final expireText = switch (sub) {
      final info? when info.isExpired => strings.expired,
      final info? when info.expireDate != null => info.expireDate!.show,
      final info? when info.hasActivePlan => strings.unlimitedTime,
      _ => strings.noActivePlanDesc,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        const XboardNoticeBanner(),
        const XboardDashboardAlerts(),
        AppCardBackdrop(
          borderRadius: AppRadius.all(AppCorner.lg),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          hasPlan
                              ? (sub?.plan?.name ?? strings.shop)
                              : strings.noActivePlan,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.headline
                              .of(context, emphasized: true)
                              .copyWith(color: colorScheme.onSurface),
                        ),
                        Text(
                          '$expireText · ${strings.walletBalance} ${formatCents(auth.balance)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.footnote
                              .of(context)
                              .copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: strings.syncSubscription,
                    onPressed: auth.isSyncing
                        ? null
                        : () {
                            unawaited(
                              ref
                                  .read(xboardAuthProvider.notifier)
                                  .syncSubscription(showFeedback: true),
                            );
                          },
                    icon: auth.isSyncing
                        ? const ActivityIndicator(size: 18)
                        : const GlyphIcon(AppGlyphs.sync),
                  ),
                ],
              ),
              if (sub != null && sub.transferEnable > 0)
                _buildTrafficProgress(context, sub, strings, colorScheme),
              if (!hasPlan) _buildNoPlanActions(ref, strings),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTrafficProgress(
    BuildContext context,
    XboardSubscribeInfo sub,
    XboardStrings strings,
    ColorScheme colorScheme,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        LinearProgressIndicator(value: sub.usageRatio, minHeight: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${sub.usedBytes.traffic.show} / ${sub.transferEnable.traffic.show}',
              style: AppTextStyle.caption1
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
            if (sub.resetDay case final days? when days > 0)
              Text(
                strings.resetInDays(days),
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildNoPlanActions(WidgetRef ref, XboardStrings strings) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton(
          onPressed: () {
            ref
                .read(currentPageLabelProvider.notifier)
                .toPage(PageLabel.profiles);
          },
          child: Text(strings.goBuyPlan),
        ),
        OutlinedButton(
          onPressed: () {
            unawaited(openXboardRechargeStore());
          },
          child: Text(strings.buyCdkRecharge),
        ),
      ],
    );
  }
}
