import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../xboard_models.dart';
import '../xboard_providers.dart';
import '../xboard_strings.dart';
import 'cdk_dialog.dart';
import 'notices_view.dart';

class XboardAccountSection extends ConsumerWidget {
  const XboardAccountSection({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final strings = XboardStrings.of(context);
    final confirmed = await dialogs.showMessage(
      context: context,
      title: strings.logout,
      message: TextSpan(text: strings.logoutConfirm),
      confirmText: strings.logout,
      destructive: true,
    );
    if (confirmed == true) {
      await ref.read(xboardAuthProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(xboardAuthProvider);
    final strings = XboardStrings.of(context);
    final colorScheme = context.colorScheme;
    final sub = auth.subscribeInfo;
    final email = auth.userInfo?.email.isNotEmpty == true
        ? auth.userInfo!.email
        : (auth.session?.email ?? '');
    final planSubtitle = switch (sub) {
      final info? when info.hasActivePlan =>
        '${info.plan?.name ?? ''} · ${info.expireDate?.show ?? strings.unlimitedTime}',
      final info? when info.isExpired => strings.expired,
      _ => strings.noActivePlan,
    };

    return generateSection(
      title: strings.account,
      items: [
        ListItem(
          leading: const GlyphIcon(AppGlyphs.profiles),
          title: Text(email.isEmpty ? strings.account : email),
          subtitle: Text(planSubtitle),
          trailing: Text(
            formatCents(auth.balance),
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .copyWith(color: colorScheme.primary),
          ),
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.sync),
          title: Text(
            auth.isSyncing ? strings.syncing : strings.syncSubscription,
          ),
          trailing: auth.isSyncing
              ? const ActivityIndicator(size: 16)
              : const GlyphIcon(AppGlyphs.chevronForward),
          onTap: auth.isSyncing
              ? null
              : () {
                  unawaited(
                    ref
                        .read(xboardAuthProvider.notifier)
                        .syncSubscription(showFeedback: true),
                  );
                },
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.openExternal),
          title: Text(strings.buyCdkRecharge),
          trailing: const GlyphIcon(AppGlyphs.openExternal),
          onTap: () {
            unawaited(openXboardRechargeStore());
          },
        ),
        ListItem(
          leading: const GlyphIcon(AppGlyphs.key),
          title: Text(strings.redeemCdk),
          trailing: const GlyphIcon(AppGlyphs.chevronForward),
          onTap: () {
            unawaited(showXboardCdkRedeemDialog(context, ref));
          },
        ),
        ListItem.open(
          leading: const GlyphIcon(AppGlyphs.info),
          title: Text(strings.notices),
          widget: const XboardNoticesView(),
        ),
        ListItem(
          leading: GlyphIcon(AppGlyphs.close, color: colorScheme.error),
          title: Text(
            strings.logout,
            style: TextStyle(color: colorScheme.error),
          ),
          onTap: () {
            unawaited(_confirmLogout(context, ref));
          },
        ),
      ],
    );
  }
}
