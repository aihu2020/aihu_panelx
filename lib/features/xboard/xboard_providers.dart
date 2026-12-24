import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/banner.dart';

import 'xboard_api.dart';
import 'xboard_config.dart';
import 'xboard_models.dart';
import 'xboard_storage.dart';
import 'xboard_strings.dart';

final xboardInitialSessionProvider = Provider<XboardSession?>((ref) => null);

@immutable
class XboardAuthState {
  const XboardAuthState({
    this.session,
    this.guestConfig = const XboardGuestConfig(),
    this.userInfo,
    this.subscribeInfo,
    this.notices = const [],
    this.plans = const [],
    this.orders = const [],
    this.isSyncing = false,
    this.isLoadingShop = false,
    this.syncError,
    this.lastSyncedAt,
  });

  final XboardSession? session;
  final XboardGuestConfig guestConfig;
  final XboardUserInfo? userInfo;
  final XboardSubscribeInfo? subscribeInfo;
  final List<XboardNotice> notices;
  final List<XboardPlan> plans;
  final List<XboardOrder> orders;
  final bool isSyncing;
  final bool isLoadingShop;
  final String? syncError;
  final DateTime? lastSyncedAt;

  bool get isLoggedIn => session?.isValid ?? false;

  int get balance => userInfo?.balance ?? 0;

  XboardOrder? get pendingOrder {
    for (final order in orders) {
      if (order.isPending) return order;
    }
    return null;
  }

  XboardAuthState copyWith({
    XboardSession? session,
    bool clearSession = false,
    XboardGuestConfig? guestConfig,
    XboardUserInfo? userInfo,
    bool clearUserInfo = false,
    XboardSubscribeInfo? subscribeInfo,
    bool clearSubscribeInfo = false,
    List<XboardNotice>? notices,
    List<XboardPlan>? plans,
    List<XboardOrder>? orders,
    bool? isSyncing,
    bool? isLoadingShop,
    String? syncError,
    bool clearSyncError = false,
    DateTime? lastSyncedAt,
  }) {
    return XboardAuthState(
      session: clearSession ? null : (session ?? this.session),
      guestConfig: guestConfig ?? this.guestConfig,
      userInfo: clearUserInfo ? null : (userInfo ?? this.userInfo),
      subscribeInfo: clearSubscribeInfo
          ? null
          : (subscribeInfo ?? this.subscribeInfo),
      notices: notices ?? this.notices,
      plans: plans ?? this.plans,
      orders: orders ?? this.orders,
      isSyncing: isSyncing ?? this.isSyncing,
      isLoadingShop: isLoadingShop ?? this.isLoadingShop,
      syncError: clearSyncError ? null : (syncError ?? this.syncError),
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

final xboardAuthProvider =
    NotifierProvider<XboardAuthNotifier, XboardAuthState>(
      XboardAuthNotifier.new,
    );

class XboardAuthNotifier extends Notifier<XboardAuthState> {
  XboardApi get _api => xboardApi;
  XboardStorage get _storage => xboardStorage;

  @override
  XboardAuthState build() {
    final initialSession = ref.read(xboardInitialSessionProvider);
    return XboardAuthState(session: initialSession);
  }

  String _requireAuth() {
    final authData = state.session?.authData;
    if (authData == null || authData.isEmpty) {
      throw XboardUnauthorizedException(XboardStrings.current.sessionExpired);
    }
    return authData;
  }

  Future<T> _guarded<T>(Future<T> Function(String authData) action) async {
    final authData = _requireAuth();
    try {
      return await action(authData);
    } on XboardUnauthorizedException catch (error) {
      unawaited(logout(sessionExpired: true));
      throw MessageException(error.message);
    }
  }

  Future<void> loadGuestConfig() async {
    try {
      final config = await _api.getGuestConfig();
      if (!ref.mounted) return;
      state = state.copyWith(guestConfig: config);
    } catch (error) {
      commonPrint.log(
        'xboard guest config error: $error',
        logLevel: LogLevel.warning,
      );
    }
  }

  Future<void> sendEmailVerify(String email) {
    return _api.sendEmailVerify(email);
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final session = await _api.login(email: email, password: password);
    await _storage.saveSession(session);
    if (!ref.mounted) return;
    state = state.copyWith(session: session, clearSyncError: true);
    unawaited(refreshAll(syncSubscription: true));
  }

  Future<void> register({
    required String email,
    required String password,
    String? emailCode,
    String? inviteCode,
  }) async {
    final session = await _api.register(
      email: email,
      password: password,
      emailCode: emailCode,
      inviteCode: inviteCode,
    );
    await _storage.saveSession(session);
    if (!ref.mounted) return;
    state = state.copyWith(session: session, clearSyncError: true);
    unawaited(refreshAll(syncSubscription: true));
  }

  Future<void> forgetPassword({
    required String email,
    required String emailCode,
    required String password,
  }) {
    return _api.forgetPassword(
      email: email,
      emailCode: emailCode,
      password: password,
    );
  }

  Future<void> refreshAll({bool syncSubscription = false}) async {
    if (!state.isLoggedIn) return;
    try {
      final results = await _guarded(
        (authData) => (
          _api.getUserInfo(authData),
          _api.getSubscribe(authData),
          _api.fetchNotices(authData),
        ).wait,
      );
      if (!ref.mounted) return;
      final (userInfo, subscribeInfo, notices) = results;
      state = state.copyWith(
        userInfo: userInfo,
        subscribeInfo: subscribeInfo,
        notices: notices,
        clearSyncError: true,
        lastSyncedAt: DateTime.now(),
      );
      if (syncSubscription) {
        await _applySubscribeToProfile(subscribeInfo);
      }
    } catch (error) {
      commonPrint.log(
        'xboard refreshAll error: $error',
        logLevel: LogLevel.warning,
      );
      if (ref.mounted) {
        state = state.copyWith(syncError: error.toString());
      }
    }
  }

  Future<void> syncSubscription({bool showFeedback = false}) async {
    if (!state.isLoggedIn || state.isSyncing) return;
    state = state.copyWith(isSyncing: true, clearSyncError: true);
    try {
      final (userInfo, subscribeInfo) = await _guarded(
        (authData) => (
          _api.getUserInfo(authData),
          _api.getSubscribe(authData),
        ).wait,
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        userInfo: userInfo,
        subscribeInfo: subscribeInfo,
        lastSyncedAt: DateTime.now(),
      );
      await _applySubscribeToProfile(subscribeInfo);
      if (showFeedback) {
        dialogs.showBanner(
          XboardStrings.current.syncSuccess,
          level: BannerLevel.success,
        );
      }
    } catch (error) {
      if (ref.mounted) {
        state = state.copyWith(syncError: error.toString());
      }
      if (showFeedback) {
        dialogs.showBanner(
          error.toString(),
          level: BannerLevel.error,
        );
      }
    } finally {
      if (ref.mounted) {
        state = state.copyWith(isSyncing: false);
      }
    }
  }

  Future<void> _applySubscribeToProfile(XboardSubscribeInfo sub) async {
    final rawUrl = sub.subscribeUrl.trim();
    if (rawUrl.isEmpty || !sub.hasActivePlan) {
      return;
    }
    final targetUrl = ensureClashMetaFlag(rawUrl);
    final label = sub.plan?.name.trim().isNotEmpty == true
        ? sub.plan!.name.trim()
        : xboardAppName;

    final profiles = ref.read(profilesProvider);
    final existingId = state.session?.managedProfileId;
    var profile = profiles.getProfile(existingId);
    profile ??= profiles.isEmpty ? null : profiles.first;
    profile = (profile ?? Profile.normal(label: label, url: targetUrl))
        .copyWith(
          type: ProfileType.url,
          label: label,
          url: targetUrl,
          autoUpdate: true,
        );

    final downloaded = await _api.downloadSubscription(
      targetUrl,
      userAgent: globalState.ua,
    );
    final core = ref.read(coreHandlerProvider);
    final headerSubInfo = SubscriptionInfo.formHString(downloaded.userinfo);
    final mergedSubInfo = sub.transferEnable > 0
        ? SubscriptionInfo(
            upload: sub.u,
            download: sub.d,
            total: sub.transferEnable,
            expire: sub.expiredAt ?? headerSubInfo.expire,
          )
        : headerSubInfo;

    final saved = await profile
        .copyWith(subscriptionInfo: mergedSubInfo)
        .saveFile(
          decompressUnlabeled(downloaded.bytes),
          validate: core.validateProfile,
        );
    if (!ref.mounted) return;

    ref.read(profilesProvider.notifier).put(saved);
    ref.read(currentProfileIdProvider.notifier).value = saved.id;

    final session = state.session;
    if (session != null && session.managedProfileId != saved.id) {
      final updated = session.copyWith(managedProfileId: saved.id);
      await _storage.saveSession(updated);
      if (ref.mounted) {
        state = state.copyWith(session: updated);
      }
    }

    unawaited(
      ref.read(setupActionProvider.notifier).applyProfile(silence: true),
    );
  }

  Future<void> loadShopData() async {
    if (!state.isLoggedIn) return;
    state = state.copyWith(isLoadingShop: true);
    try {
      final (userInfo, plans, orders) = await _guarded(
        (authData) => (
          _api.getUserInfo(authData),
          _api.fetchPlans(authData),
          _api.fetchOrders(authData),
        ).wait,
      );
      if (!ref.mounted) return;
      state = state.copyWith(
        userInfo: userInfo,
        plans: plans,
        orders: orders,
      );
    } finally {
      if (ref.mounted) {
        state = state.copyWith(isLoadingShop: false);
      }
    }
  }

  Future<XboardCoupon> checkCoupon({
    required String code,
    required int planId,
  }) {
    return _guarded(
      (authData) => _api.checkCoupon(authData, code: code, planId: planId),
    );
  }

  Future<XboardCdkRedeemResult> redeemCdk(String code) async {
    final result = await _guarded(
      (authData) => _api.redeemGiftCard(authData, code),
    );
    await refreshAll(syncSubscription: true);
    unawaited(loadShopData());
    return result;
  }

  Future<void> purchasePlanWithBalance({
    required int planId,
    required String period,
    String? couponCode,
  }) async {
    await _guarded((authData) async {
      final tradeNo = await _api.createOrder(
        authData,
        planId: planId,
        period: period,
        couponCode: couponCode,
      );
      await _api.checkoutBalanceOrder(authData, tradeNo);
    });
    await refreshAll(syncSubscription: true);
    await loadShopData();
  }

  Future<void> payPendingOrderWithBalance(String tradeNo) async {
    await _guarded(
      (authData) => _api.checkoutBalanceOrder(authData, tradeNo),
    );
    await refreshAll(syncSubscription: true);
    await loadShopData();
  }

  Future<void> cancelOrder(String tradeNo) async {
    await _guarded((authData) => _api.cancelOrder(authData, tradeNo));
    await loadShopData();
  }

  Future<void> logout({bool sessionExpired = false}) async {
    try {
      if (ref.read(isStartProvider)) {
        await ref.read(setupActionProvider.notifier).setRunning(false);
      }
    } catch (error) {
      commonPrint.log(
        'xboard logout stop error: $error',
        logLevel: LogLevel.warning,
      );
    }
    final profilesAction = ref.read(profilesActionProvider.notifier);
    final profileIds = [for (final p in ref.read(profilesProvider)) p.id];
    for (final id in profileIds) {
      try {
        await profilesAction.deleteProfile(id);
      } catch (error) {
        commonPrint.log(
          'xboard logout deleteProfile($id) error: $error',
          logLevel: LogLevel.warning,
        );
      }
    }
    await _storage.clearSession();
    if (!ref.mounted) return;
    state = XboardAuthState(guestConfig: state.guestConfig);
    if (sessionExpired) {
      dialogs.showBanner(
        XboardStrings.current.sessionExpired,
        level: BannerLevel.warning,
      );
    }
  }
}
