import 'dart:async';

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
        Container(
          padding: const EdgeInsets.all(16),
          decoration: ShapeDecoration(
            color: SurfaceLevel.card.colorOf(colorScheme),
            shape: AppShape.all(AppCorner.lg),
          ),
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
              if (sub != null && sub.transferEnable > 0) ...[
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
              if (!hasPlan)
                Wrap(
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
                ),
            ],
          ),
        ),
      ],
    );
  }
}
