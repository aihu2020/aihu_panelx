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

class XboardShopView extends ConsumerStatefulWidget {
  const XboardShopView({super.key});

  @override
  ConsumerState<XboardShopView> createState() => _XboardShopViewState();
}

class _XboardShopViewState extends ConsumerState<XboardShopView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(xboardAuthProvider.notifier).loadShopData());
    });
  }

  void _openCheckout(XboardPlan plan) {
    unawaited(
      showFormSheet<void>(
        context: context,
        builder: (_) => _PlanCheckoutSheet(plan: plan),
      ),
    );
  }

  void _openOrders() {
    unawaited(
      showSheet<void>(
        context: context,
        builder: (_) => const _OrdersSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = XboardStrings.of(context);
    final auth = ref.watch(xboardAuthProvider);
    final pendingOrder = auth.pendingOrder;
    return Scaffold(
      title: strings.plansTitle,
      isLoading: auth.isLoadingShop,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.info,
          tooltip: strings.notices,
          onPressed: () {
            unawaited(BaseNavigator.push(context, const XboardNoticesView()));
          },
        ),
        IconButtonData(
          glyph: AppGlyphs.profiles,
          tooltip: strings.orders,
          onPressed: _openOrders,
        ),
        IconButtonData(
          glyph: AppGlyphs.refresh,
          tooltip: strings.refresh,
          onPressed: () {
            unawaited(ref.read(xboardAuthProvider.notifier).loadShopData());
          },
        ),
      ],
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.contentTopPadding,
          bottom: 24 + context.bottomInset,
        ),
        children: [
          _WalletRechargeCard(balance: auth.balance),
          const SizedBox(height: 12),
          if (pendingOrder != null) ...[
            _PendingOrderBanner(
              order: pendingOrder,
              balance: auth.balance,
              onOpenOrders: _openOrders,
            ),
            const SizedBox(height: 12),
          ],
          if (auth.plans.isEmpty && !auth.isLoadingShop)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  strings.noPlans,
                  style: AppTextStyle.body
                      .of(context)
                      .copyWith(color: context.colorScheme.onSurfaceVariant),
                ),
              ),
            )
          else
            for (final plan in auth.plans) ...[
              _PlanCard(plan: plan, onSelect: () => _openCheckout(plan)),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _WalletRechargeCard extends ConsumerWidget {
  const _WalletRechargeCard({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = XboardStrings.of(context);
    final colorScheme = context.colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(colorScheme),
        shape: AppShape.all(AppCorner.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      strings.walletBalance,
                      style: AppTextStyle.footnote
                          .of(context)
                          .copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    Text(
                      formatCents(balance),
                      style: AppTextStyle.title1
                          .of(context, emphasized: true)
                          .copyWith(color: colorScheme.primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            strings.cdkGuide,
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () {
                  unawaited(openXboardRechargeStore());
                },
                icon: const GlyphIcon(
                  AppGlyphs.openExternal,
                  size: 16,
                  fill: 1,
                ),
                label: Text(strings.buyCdkRecharge),
              ),
              OutlinedButton(
                onPressed: () {
                  unawaited(showXboardCdkRedeemDialog(context, ref));
                },
                child: Text(strings.redeemCdk),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PendingOrderBanner extends ConsumerWidget {
  const _PendingOrderBanner({
    required this.order,
    required this.balance,
    required this.onOpenOrders,
  });

  final XboardOrder order;
  final int balance;
  final VoidCallback onOpenOrders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = XboardStrings.of(context);
    final colorScheme = context.colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(
        color: colorScheme.warningContainer,
        shape: AppShape.all(AppCorner.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            strings.pendingOrderTip,
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .copyWith(color: colorScheme.onWarningContainer),
          ),
          Text(
            '${order.planName.isNotEmpty ? order.planName : order.tradeNo}'
            ' · ${formatCents(order.totalAmount)}',
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: colorScheme.onWarningContainer),
          ),
          Row(
            spacing: 8,
            children: [
              TextButton(
                onPressed: onOpenOrders,
                child: Text(strings.orders),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    await ref
                        .read(xboardAuthProvider.notifier)
                        .cancelOrder(order.tradeNo);
                    dialogs.showBanner(strings.orderCancelled);
                  } catch (error) {
                    dialogs.showBanner(
                      error.toString(),
                      level: BannerLevel.error,
                    );
                  }
                },
                child: Text(strings.cancelOrder),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.onSelect});

  final XboardPlan plan;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final strings = XboardStrings.of(context);
    final colorScheme = context.colorScheme;
    final lowest = plan.lowestPrice;
    final description = stripHtmlTags(plan.content);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(colorScheme),
        shape: AppShape.all(AppCorner.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  plan.name,
                  style: AppTextStyle.title3
                      .of(context, emphasized: true)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
              if (lowest != null)
                Text(
                  formatCents(lowest),
                  style: AppTextStyle.title3
                      .of(context, emphasized: true)
                      .copyWith(color: colorScheme.primary),
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (plan.transferEnable > 0)
                Chip(label: strings.monthlyTraffic(plan.transferEnable)),
              if (plan.speedLimit case final speed? when speed > 0)
                Chip(label: strings.speedLimit(speed)),
              if (plan.deviceLimit case final devices? when devices > 0)
                Chip(label: strings.deviceLimit(devices)),
            ],
          ),
          if (description.isNotEmpty)
            Text(
              description,
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              onPressed: plan.availablePeriods.isEmpty ? null : onSelect,
              child: Text(strings.buyNow),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCheckoutSheet extends ConsumerStatefulWidget {
  const _PlanCheckoutSheet({required this.plan});

  final XboardPlan plan;

  @override
  ConsumerState<_PlanCheckoutSheet> createState() => _PlanCheckoutSheetState();
}

class _PlanCheckoutSheetState extends ConsumerState<_PlanCheckoutSheet> {
  final _couponController = TextEditingController();
  late String _period;
  XboardCoupon? _coupon;
  bool _checkingCoupon = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _period = widget.plan.availablePeriods.first.key;
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  int get _basePrice => widget.plan.prices[_period] ?? 0;

  int get _discount => _coupon?.discountFor(_basePrice) ?? 0;

  int get _payable => (_basePrice - _discount).clamp(0, _basePrice);

  Future<void> _verifyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _checkingCoupon = true;
      _error = null;
    });
    try {
      final coupon = await ref
          .read(xboardAuthProvider.notifier)
          .checkCoupon(code: code, planId: widget.plan.id);
      if (!mounted) return;
      setState(() => _coupon = coupon);
      dialogs.showBanner(
        XboardStrings.of(context).couponApplied,
        level: BannerLevel.success,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _coupon = null;
        _error = error.toString();
      });
    } finally {
      if (mounted) setState(() => _checkingCoupon = false);
    }
  }

  Future<void> _submitOrder() async {
    final strings = XboardStrings.of(context);
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(xboardAuthProvider.notifier)
          .purchasePlanWithBalance(
            planId: widget.plan.id,
            period: _period,
            couponCode: _coupon?.code,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      dialogs.showBanner(strings.purchaseSuccess, level: BannerLevel.success);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.toString();
      });
    }
  }

  Widget _priceRow(BuildContext context, String label, String value) {
    final colorScheme = context.colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyle.subheadline
              .of(context)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
        Text(
          value,
          style: AppTextStyle.subheadline
              .of(context, emphasized: true)
              .copyWith(color: colorScheme.onSurface),
        ),
      ],
    );
  }

  Widget _buildPriceSummary(
    BuildContext context,
    XboardStrings strings,
    int balance,
  ) {
    final colorScheme = context.colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(colorScheme),
        shape: AppShape.all(AppCorner.lg),
      ),
      child: Column(
        spacing: 8,
        children: [
          _priceRow(context, strings.originalPrice, formatCents(_basePrice)),
          if (_discount > 0)
            _priceRow(context, strings.discount, '-${formatCents(_discount)}'),
          _priceRow(context, strings.payableAmount, formatCents(_payable)),
          _priceRow(context, strings.currentBalance, formatCents(balance)),
        ],
      ),
    );
  }

  Widget _buildCheckoutActions(
    BuildContext context,
    XboardStrings strings,
    bool hasEnough,
  ) {
    final colorScheme = context.colorScheme;
    if (hasEnough) {
      return SizedBox(
        height: 46,
        child: FilledButton(
          onPressed: _submitting ? null : () => unawaited(_submitOrder()),
          child: _submitting
              ? ActivityIndicator(size: 18, color: colorScheme.onPrimary)
              : Text(strings.payWithBalance),
        ),
      );
    }
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: () {
            unawaited(openXboardRechargeStore());
          },
          icon: const GlyphIcon(AppGlyphs.openExternal, size: 16, fill: 1),
          label: Text(strings.buyCdkRecharge),
        ),
        OutlinedButton(
          onPressed: () {
            unawaited(showXboardCdkRedeemDialog(context, ref));
          },
          child: Text(strings.redeemCdk),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = XboardStrings.of(context);
    final balance = ref.watch(xboardAuthProvider.select((s) => s.balance));
    final colorScheme = context.colorScheme;
    final hasEnough = balance >= _payable;
    final shortfall = (_payable - balance).clamp(0, _payable);
    return Scaffold(
      title: strings.confirmOrder,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.contentTopPadding,
          bottom: 24 + context.bottomInset,
        ),
        children: [
          Text(
            widget.plan.name,
            style: AppTextStyle.title3
                .of(context, emphasized: true)
                .copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 12),
          Text(
            strings.selectPeriod,
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in widget.plan.availablePeriods)
                Chip(
                  label:
                      '${strings.periodLabel(entry.key)} ${formatCents(entry.value)}',
                  selected: _period == entry.key,
                  onPressed: () => setState(() => _period = entry.key),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _couponController,
                  autocorrect: false,
                  enableIMEPersonalizedLearning: false,
                  decoration: InputDecoration(hintText: strings.couponCode),
                ),
              ),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: _checkingCoupon
                      ? null
                      : () => unawaited(_verifyCoupon()),
                  child: _checkingCoupon
                      ? const ActivityIndicator(size: 16)
                      : Text(strings.applyCoupon),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildPriceSummary(context, strings, balance),
          if (!hasEnough) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: ShapeDecoration(
                color: colorScheme.warningContainer,
                shape: AppShape.all(AppCorner.md),
              ),
              child: Text(
                strings.balanceShortfall(formatCents(shortfall)),
                style: AppTextStyle.footnote
                    .of(context)
                    .copyWith(color: colorScheme.onWarningContainer),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: AppTextStyle.footnote
                  .of(context)
                  .copyWith(color: colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          _buildCheckoutActions(context, strings, hasEnough),
        ],
      ),
    );
  }
}

class _OrdersSheet extends ConsumerWidget {
  const _OrdersSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = XboardStrings.of(context);
    final auth = ref.watch(xboardAuthProvider);
    final colorScheme = context.colorScheme;
    return Scaffold(
      title: strings.orders,
      body: auth.orders.isEmpty
          ? Center(
              child: Text(
                strings.noOrders,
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
                for (final order in auth.orders) ...[
                  _OrderCard(order: order, balance: auth.balance),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

class _OrderCard extends ConsumerWidget {
  const _OrderCard({required this.order, required this.balance});

  final XboardOrder order;
  final int balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = XboardStrings.of(context);
    final colorScheme = context.colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: ShapeDecoration(
        color: SurfaceLevel.card.colorOf(colorScheme),
        shape: AppShape.all(AppCorner.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.planName.isNotEmpty ? order.planName : order.tradeNo,
                  style: AppTextStyle.headline
                      .of(context, emphasized: true)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
              Text(
                strings.orderStatusLabel(order.status),
                style: AppTextStyle.footnote
                    .of(context, emphasized: true)
                    .copyWith(
                      color: order.isPending
                          ? colorScheme.warning
                          : colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
          Text(
            '${strings.periodLabel(order.period)} · ${formatCents(order.totalAmount)}',
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          if (order.isPending)
            Row(
              spacing: 8,
              children: [
                if (balance >= order.totalAmount)
                  FilledButton(
                    onPressed: () async {
                      try {
                        await ref
                            .read(xboardAuthProvider.notifier)
                            .payPendingOrderWithBalance(order.tradeNo);
                        dialogs.showBanner(
                          strings.purchaseSuccess,
                          level: BannerLevel.success,
                        );
                      } catch (error) {
                        dialogs.showBanner(
                          error.toString(),
                          level: BannerLevel.error,
                        );
                      }
                    },
                    child: Text(strings.payOrder),
                  )
                else
                  FilledButton.icon(
                    onPressed: () {
                      unawaited(openXboardRechargeStore());
                    },
                    icon: const GlyphIcon(
                      AppGlyphs.openExternal,
                      size: 16,
                      fill: 1,
                    ),
                    label: Text(strings.buyCdkRecharge),
                  ),
                OutlinedButton(
                  onPressed: () async {
                    try {
                      await ref
                          .read(xboardAuthProvider.notifier)
                          .cancelOrder(order.tradeNo);
                      dialogs.showBanner(strings.orderCancelled);
                    } catch (error) {
                      dialogs.showBanner(
                        error.toString(),
                        level: BannerLevel.error,
                      );
                    }
                  },
                  child: Text(strings.cancelOrder),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
