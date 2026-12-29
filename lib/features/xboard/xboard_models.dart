import 'package:flutter/foundation.dart';

int _asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

int? _asNullableInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

bool _asBool(Object? value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final lower = value.toLowerCase();
    if (lower == 'true' || lower == '1') return true;
    if (lower == 'false' || lower == '0') return false;
  }
  return fallback;
}

String _asString(Object? value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

String formatCents(int cents) {
  final negative = cents < 0;
  final abs = cents.abs();
  final yuan = abs ~/ 100;
  final rem = (abs % 100).toString().padLeft(2, '0');
  return '${negative ? '-' : ''}¥$yuan.$rem';
}

String stripHtmlTags(String raw) {
  return raw
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

@immutable
class XboardSession {
  const XboardSession({
    required this.authData,
    required this.email,
    this.token = '',
    this.managedProfileId,
  });

  final String authData;
  final String email;
  final String token;
  final int? managedProfileId;

  bool get isValid => authData.isNotEmpty;

  XboardSession copyWith({
    String? authData,
    String? email,
    String? token,
    int? managedProfileId,
    bool clearManagedProfile = false,
  }) {
    return XboardSession(
      authData: authData ?? this.authData,
      email: email ?? this.email,
      token: token ?? this.token,
      managedProfileId: clearManagedProfile
          ? null
          : (managedProfileId ?? this.managedProfileId),
    );
  }

  Map<String, Object?> toJson() => {
    'authData': authData,
    'email': email,
    'token': token,
    'managedProfileId': managedProfileId,
  };

  factory XboardSession.fromJson(Map<String, Object?> json) {
    return XboardSession(
      authData: _asString(json['authData']),
      email: _asString(json['email']),
      token: _asString(json['token']),
      managedProfileId: _asNullableInt(json['managedProfileId']),
    );
  }
}

@immutable
class XboardGuestConfig {
  const XboardGuestConfig({
    this.isEmailVerify = true,
    this.isInviteForce = false,
    this.tosUrl,
    this.appDescription = '',
    this.logo,
    this.emailWhitelistSuffix = const [],
  });

  final bool isEmailVerify;
  final bool isInviteForce;
  final String? tosUrl;
  final String appDescription;
  final String? logo;
  final List<String> emailWhitelistSuffix;

  factory XboardGuestConfig.fromJson(Map<String, Object?> json) {
    final rawSuffix = json['email_whitelist_suffix'];
    final suffixes = rawSuffix is List
        ? [for (final item in rawSuffix) _asString(item)]
        : const <String>[];
    return XboardGuestConfig(
      isEmailVerify: _asBool(json['is_email_verify'], true),
      isInviteForce: _asBool(json['is_invite_force']),
      tosUrl: json['tos_url'] is String ? json['tos_url'] as String : null,
      appDescription: _asString(json['app_description']),
      logo: json['logo'] is String ? json['logo'] as String : null,
      emailWhitelistSuffix: suffixes,
    );
  }
}

@immutable
class XboardUserInfo {
  const XboardUserInfo({
    required this.email,
    this.balance = 0,
    this.commissionBalance = 0,
    this.expiredAt,
    this.planId,
    this.transferEnable = 0,
    this.u = 0,
    this.d = 0,
  });

  final String email;
  final int balance;
  final int commissionBalance;
  final int? expiredAt;
  final int? planId;
  final int transferEnable;
  final int u;
  final int d;

  factory XboardUserInfo.fromJson(Map<String, Object?> json) {
    return XboardUserInfo(
      email: _asString(json['email']),
      balance: _asInt(json['balance']),
      commissionBalance: _asInt(json['commission_balance']),
      expiredAt: _asNullableInt(json['expired_at']),
      planId: _asNullableInt(json['plan_id']),
      transferEnable: _asInt(json['transfer_enable']),
      u: _asInt(json['u']),
      d: _asInt(json['d']),
    );
  }
}

@immutable
class XboardPlanSummary {
  const XboardPlanSummary({
    required this.id,
    required this.name,
    this.content = '',
    this.resetPrice,
  });

  final int id;
  final String name;
  final String content;
  final int? resetPrice;

  factory XboardPlanSummary.fromJson(Map<String, Object?> json) {
    return XboardPlanSummary(
      id: _asInt(json['id']),
      name: _asString(json['name']),
      content: _asString(json['content']),
      resetPrice: _asNullableInt(json['reset_price']),
    );
  }
}

@immutable
class XboardSubscribeInfo {
  const XboardSubscribeInfo({
    this.planId,
    this.token = '',
    this.expiredAt,
    this.u = 0,
    this.d = 0,
    this.transferEnable = 0,
    this.email = '',
    this.uuid = '',
    this.resetDay,
    this.subscribeUrl = '',
    this.plan,
  });

  final int? planId;
  final String token;
  final int? expiredAt;
  final int u;
  final int d;
  final int transferEnable;
  final String email;
  final String uuid;
  final int? resetDay;
  final String subscribeUrl;
  final XboardPlanSummary? plan;

  int get usedBytes => u + d;

  int get remainingBytes =>
      transferEnable > usedBytes ? transferEnable - usedBytes : 0;

  double get usageRatio =>
      transferEnable > 0 ? (usedBytes / transferEnable).clamp(0.0, 1.0) : 0.0;

  double get remainingRatio => transferEnable > 0
      ? (remainingBytes / transferEnable).clamp(0.0, 1.0)
      : 0.0;

  DateTime? get expireDate => expiredAt != null && expiredAt! > 0
      ? DateTime.fromMillisecondsSinceEpoch(expiredAt! * 1000)
      : null;

  bool get isExpired {
    final date = expireDate;
    return date != null && date.isBefore(DateTime.now());
  }

  bool get hasActivePlan => planId != null && planId! > 0 && !isExpired;

  Duration? remainingTime([DateTime? now]) {
    final date = expireDate;
    if (planId == null || planId! <= 0 || date == null) {
      return null;
    }
    final current = now ?? DateTime.now();
    if (date.isBefore(current)) {
      return null;
    }
    return date.difference(current);
  }

  bool isExpiringSoon([DateTime? now]) {
    final remaining = remainingTime(now);
    return remaining != null && remaining <= const Duration(days: 7);
  }

  int? remainingDays([DateTime? now]) {
    final remaining = remainingTime(now);
    if (remaining == null) {
      return null;
    }
    return (remaining.inSeconds / Duration.secondsPerDay).ceil();
  }

  bool get isLowTraffic =>
      hasActivePlan && transferEnable > 0 && remainingRatio <= 0.20;

  factory XboardSubscribeInfo.fromJson(Map<String, Object?> json) {
    final rawPlan = json['plan'];
    return XboardSubscribeInfo(
      planId: _asNullableInt(json['plan_id']),
      token: _asString(json['token']),
      expiredAt: _asNullableInt(json['expired_at']),
      u: _asInt(json['u']),
      d: _asInt(json['d']),
      transferEnable: _asInt(json['transfer_enable']),
      email: _asString(json['email']),
      uuid: _asString(json['uuid']),
      resetDay: _asNullableInt(json['reset_day']),
      subscribeUrl: _asString(json['subscribe_url']),
      plan: rawPlan is Map
          ? XboardPlanSummary.fromJson(Map<String, Object?>.from(rawPlan))
          : null,
    );
  }
}

@immutable
class XboardNotice {
  const XboardNotice({
    required this.id,
    required this.title,
    required this.content,
    this.imgUrl,
    this.tags = const [],
    this.createdAt = 0,
    this.updatedAt = 0,
  });

  final int id;
  final String title;
  final String content;
  final String? imgUrl;
  final List<String> tags;
  final int createdAt;
  final int updatedAt;

  DateTime? get displayDate {
    final ts = updatedAt > 0 ? updatedAt : createdAt;
    return ts > 0 ? DateTime.fromMillisecondsSinceEpoch(ts * 1000) : null;
  }

  factory XboardNotice.fromJson(Map<String, Object?> json) {
    final rawTags = json['tags'];
    return XboardNotice(
      id: _asInt(json['id']),
      title: _asString(json['title']),
      content: _asString(json['content']),
      imgUrl: json['img_url'] is String ? json['img_url'] as String : null,
      tags: rawTags is List
          ? [for (final item in rawTags) _asString(item)]
          : const [],
      createdAt: _asInt(json['created_at']),
      updatedAt: _asInt(json['updated_at']),
    );
  }
}

const xboardPeriodOrder = [
  'month_price',
  'quarter_price',
  'half_year_price',
  'year_price',
  'two_year_price',
  'three_year_price',
  'onetime_price',
  'reset_price',
];

@immutable
class XboardPlan {
  const XboardPlan({
    required this.id,
    required this.name,
    this.content = '',
    this.transferEnable = 0,
    this.speedLimit,
    this.deviceLimit,
    this.prices = const {},
  });

  final int id;
  final String name;
  final String content;
  final int transferEnable;
  final int? speedLimit;
  final int? deviceLimit;
  final Map<String, int> prices;

  List<MapEntry<String, int>> get availablePeriods => [
    for (final key in xboardPeriodOrder)
      if (prices[key] case final price? when price >= 0) MapEntry(key, price),
  ];

  int? get lowestPrice {
    final entries = availablePeriods;
    if (entries.isEmpty) return null;
    var min = entries.first.value;
    for (final entry in entries) {
      if (entry.value < min) min = entry.value;
    }
    return min;
  }

  factory XboardPlan.fromJson(Map<String, Object?> json) {
    final prices = <String, int>{};
    for (final key in xboardPeriodOrder) {
      final raw = _asNullableInt(json[key]);
      if (raw != null) {
        prices[key] = raw;
      }
    }
    return XboardPlan(
      id: _asInt(json['id']),
      name: _asString(json['name']),
      content: _asString(json['content']),
      transferEnable: _asInt(json['transfer_enable']),
      speedLimit: _asNullableInt(json['speed_limit']),
      deviceLimit: _asNullableInt(json['device_limit']),
      prices: prices,
    );
  }
}

@immutable
class XboardCoupon {
  const XboardCoupon({
    required this.code,
    required this.type,
    required this.value,
    this.name = '',
    this.limitPeriod = const [],
  });

  final String code;
  final int type;
  final int value;
  final String name;
  final List<String> limitPeriod;

  int discountFor(int priceCents) {
    if (type == 1) {
      return value.clamp(0, priceCents);
    }
    if (type == 2) {
      return ((priceCents * value) / 100).round().clamp(0, priceCents);
    }
    return 0;
  }

  factory XboardCoupon.fromJson(String code, Map<String, Object?> json) {
    final rawPeriods = json['limit_period'];
    return XboardCoupon(
      code: code,
      type: _asInt(json['type']),
      value: _asInt(json['value']),
      name: _asString(json['name']),
      limitPeriod: rawPeriods is List
          ? [for (final item in rawPeriods) _asString(item)]
          : const [],
    );
  }
}

@immutable
class XboardOrder {
  const XboardOrder({
    required this.tradeNo,
    required this.planId,
    required this.period,
    required this.totalAmount,
    this.balanceAmount = 0,
    this.discountAmount = 0,
    this.status = 0,
    this.createdAt = 0,
    this.planName = '',
  });

  final String tradeNo;
  final int planId;
  final String period;
  final int totalAmount;
  final int balanceAmount;
  final int discountAmount;
  final int status;
  final int createdAt;
  final String planName;

  bool get isPending => status == 0;

  DateTime? get createdDate => createdAt > 0
      ? DateTime.fromMillisecondsSinceEpoch(createdAt * 1000)
      : null;

  factory XboardOrder.fromJson(Map<String, Object?> json) {
    final rawPlan = json['plan'];
    final planName = rawPlan is Map ? _asString(rawPlan['name']) : '';
    return XboardOrder(
      tradeNo: _asString(json['trade_no']),
      planId: _asInt(json['plan_id']),
      period: _asString(json['period']),
      totalAmount: _asInt(json['total_amount']),
      balanceAmount: _asInt(json['balance_amount']),
      discountAmount: _asInt(json['discount_amount']),
      status: _asInt(json['status']),
      createdAt: _asInt(json['created_at']),
      planName: planName,
    );
  }
}

@immutable
class XboardCdkRedeemResult {
  const XboardCdkRedeemResult({required this.message, this.value});

  final String message;
  final int? value;
}
