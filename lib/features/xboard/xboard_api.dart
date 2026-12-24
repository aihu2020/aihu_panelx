import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/exception.dart';

import 'xboard_config.dart';
import 'xboard_models.dart';
import 'xboard_strings.dart';

class XboardUnauthorizedException implements Exception {
  const XboardUnauthorizedException(this.message);

  final String message;

  @override
  String toString() => message;
}

class XboardApi {
  XboardApi({String? baseUrl, Dio? dio})
    : baseUrl = normalizeXboardUrl(baseUrl ?? xboardBaseUrl),
      _dio = dio ?? _createDirectDio(normalizeXboardUrl(baseUrl ?? xboardBaseUrl));

  final String baseUrl;
  final Dio _dio;

  static Dio _createDirectDio(String baseUrl) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(seconds: 15),
        headers: {
          HttpHeaders.acceptHeader: 'application/json',
          HttpHeaders.userAgentHeader: browserUa,
        },
        validateStatus: (status) => status != null && status < 500,
      ),
    );
    // Bypass FlClashHttpOverrides so auth and recharge keep working if nodes fail.
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () => HttpClient()..findProxy = (_) => 'DIRECT',
    );
    return dio;
  }

  Options _authOptions(String authData) => Options(
    headers: {HttpHeaders.authorizationHeader: authData},
  );

  Future<Object?> _request(
    String method,
    String path, {
    String? authData,
    Object? data,
    Map<String, Object?>? queryParameters,
  }) async {
    try {
      final response = await _dio.request<Object?>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: (authData == null ? Options() : _authOptions(authData))
            .copyWith(method: method),
      );
      return _unwrapResponse(response, hasAuth: authData != null);
    } on XboardUnauthorizedException {
      rethrow;
    } on MessageException {
      rethrow;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if ((status == 401 || status == 403) && authData != null) {
        throw XboardUnauthorizedException(XboardStrings.current.sessionExpired);
      }
      final serverMessage = _extractErrorMessage(error.response?.data);
      throw MessageException(
        serverMessage ?? XboardStrings.current.networkError,
      );
    }
  }

  Object? _unwrapResponse(Response<Object?> response, {required bool hasAuth}) {
    final status = response.statusCode ?? 0;
    final body = response.data;
    if ((status == 401 || status == 403) && hasAuth) {
      throw XboardUnauthorizedException(
        _extractErrorMessage(body) ?? XboardStrings.current.sessionExpired,
      );
    }
    if (status < 200 || status >= 300) {
      throw MessageException(
        _extractErrorMessage(body) ?? 'HTTP $status',
      );
    }
    if (body is Map) {
      final map = Map<String, Object?>.from(body);
      final statusText = map['status'];
      if (statusText is String && statusText.toLowerCase() == 'fail') {
        throw MessageException(
          _extractErrorMessage(map) ?? XboardStrings.current.networkError,
        );
      }
      if (map.containsKey('data')) {
        return map['data'];
      }
      return map;
    }
    return body;
  }

  String? _extractErrorMessage(Object? body) {
    if (body is Map) {
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) {
          return first.first.toString();
        }
        if (first != null) {
          return first.toString();
        }
      }
      final message = body['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
    }
    if (body is String && body.trim().isNotEmpty && !body.trim().startsWith('<')) {
      return body.trim();
    }
    return null;
  }

  Map<String, Object?> _asMap(Object? data) {
    if (data is Map) {
      return Map<String, Object?>.from(data);
    }
    return const {};
  }

  List<Map<String, Object?>> _asMapList(Object? data) {
    if (data is List) {
      return [
        for (final item in data)
          if (item is Map) Map<String, Object?>.from(item),
      ];
    }
    return const [];
  }

  Future<XboardGuestConfig> getGuestConfig() async {
    final data = await _request('GET', '/api/v1/guest/comm/config');
    return XboardGuestConfig.fromJson(_asMap(data));
  }

  Future<void> sendEmailVerify(String email) async {
    await _request(
      'POST',
      '/api/v1/passport/comm/sendEmailVerify',
      data: {'email': email.trim()},
    );
  }

  Future<XboardSession> login({
    required String email,
    required String password,
  }) async {
    final data = _asMap(
      await _request(
        'POST',
        '/api/v1/passport/auth/login',
        data: {'email': email.trim(), 'password': password},
      ),
    );
    final authData = (data['auth_data'] ?? '').toString();
    final token = (data['token'] ?? '').toString();
    if (authData.isEmpty) {
      throw MessageException(XboardStrings.current.networkError);
    }
    return XboardSession(
      authData: authData,
      token: token,
      email: email.trim(),
    );
  }

  Future<XboardSession> register({
    required String email,
    required String password,
    String? emailCode,
    String? inviteCode,
  }) async {
    final payload = <String, Object?>{
      'email': email.trim(),
      'password': password,
      if (emailCode != null && emailCode.trim().isNotEmpty)
        'email_code': emailCode.trim(),
      if (inviteCode != null && inviteCode.trim().isNotEmpty)
        'invite_code': inviteCode.trim(),
    };
    final data = _asMap(
      await _request('POST', '/api/v1/passport/auth/register', data: payload),
    );
    final authData = (data['auth_data'] ?? '').toString();
    final token = (data['token'] ?? '').toString();
    if (authData.isEmpty) {
      throw MessageException(XboardStrings.current.networkError);
    }
    return XboardSession(
      authData: authData,
      token: token,
      email: email.trim(),
    );
  }

  Future<void> forgetPassword({
    required String email,
    required String emailCode,
    required String password,
  }) async {
    await _request(
      'POST',
      '/api/v1/passport/auth/forget',
      data: {
        'email': email.trim(),
        'email_code': emailCode.trim(),
        'password': password,
      },
    );
  }

  Future<XboardUserInfo> getUserInfo(String authData) async {
    final data = await _request('GET', '/api/v1/user/info', authData: authData);
    return XboardUserInfo.fromJson(_asMap(data));
  }

  Future<XboardSubscribeInfo> getSubscribe(String authData) async {
    final data = await _request(
      'GET',
      '/api/v1/user/getSubscribe',
      authData: authData,
    );
    return XboardSubscribeInfo.fromJson(_asMap(data));
  }

  Future<List<XboardNotice>> fetchNotices(String authData) async {
    final data = await _request(
      'GET',
      '/api/v1/user/notice/fetch',
      authData: authData,
    );
    return [for (final item in _asMapList(data)) XboardNotice.fromJson(item)];
  }

  Future<List<XboardPlan>> fetchPlans(String authData) async {
    final data = await _request(
      'GET',
      '/api/v1/user/plan/fetch',
      authData: authData,
    );
    return [for (final item in _asMapList(data)) XboardPlan.fromJson(item)];
  }

  Future<XboardCoupon> checkCoupon(
    String authData, {
    required String code,
    required int planId,
  }) async {
    final data = await _request(
      'POST',
      '/api/v1/user/coupon/check',
      authData: authData,
      data: {'code': code.trim(), 'plan_id': planId},
    );
    return XboardCoupon.fromJson(code.trim(), _asMap(data));
  }

  Future<String> createOrder(
    String authData, {
    required int planId,
    required String period,
    String? couponCode,
  }) async {
    final data = await _request(
      'POST',
      '/api/v1/user/order/save',
      authData: authData,
      data: {
        'plan_id': planId,
        'period': period,
        if (couponCode != null && couponCode.trim().isNotEmpty)
          'coupon_code': couponCode.trim(),
      },
    );
    final tradeNo = data?.toString() ?? '';
    if (tradeNo.isEmpty) {
      throw MessageException(XboardStrings.current.networkError);
    }
    return tradeNo;
  }

  Future<List<XboardOrder>> fetchOrders(String authData) async {
    final data = await _request(
      'GET',
      '/api/v1/user/order/fetch',
      authData: authData,
    );
    return [for (final item in _asMapList(data)) XboardOrder.fromJson(item)];
  }

  Future<void> cancelOrder(String authData, String tradeNo) async {
    await _request(
      'POST',
      '/api/v1/user/order/cancel',
      authData: authData,
      data: {'trade_no': tradeNo},
    );
  }

  Future<void> checkoutBalanceOrder(String authData, String tradeNo) async {
    await _request(
      'POST',
      '/api/v1/user/order/checkout',
      authData: authData,
      data: {'trade_no': tradeNo},
    );
  }

  Future<XboardCdkRedeemResult> redeemGiftCard(
    String authData,
    String code,
  ) async {
    try {
      final response = await _dio.post<Object?>(
        '/api/v1/user/gift-card/redeem',
        data: {'code': code.trim()},
        options: _authOptions(authData),
      );
      final data = _unwrapResponse(response, hasAuth: true);
      final body = response.data;
      final message = body is Map && body['message'] is String
          ? body['message'] as String
          : XboardStrings.current.cdkRedeemSuccess;
      final value = data is Map && data['value'] is num
          ? (data['value'] as num).toInt()
          : null;
      return XboardCdkRedeemResult(message: message, value: value);
    } on XboardUnauthorizedException {
      rethrow;
    } on MessageException {
      rethrow;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        throw XboardUnauthorizedException(XboardStrings.current.sessionExpired);
      }
      throw MessageException(
        _extractErrorMessage(error.response?.data) ??
            XboardStrings.current.networkError,
      );
    }
  }

  Future<({Uint8List bytes, String? userinfo})> downloadSubscription(
    String url, {
    required String userAgent,
  }) async {
    try {
      final response = await _dio.get<Uint8List>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {HttpHeaders.userAgentHeader: userAgent},
        ),
      );
      final status = response.statusCode ?? 0;
      if (status < 200 || status >= 300) {
        throw MessageException('HTTP $status');
      }
      return (
        bytes: response.data ?? Uint8List(0),
        userinfo: response.headers.value('subscription-userinfo'),
      );
    } on MessageException {
      rethrow;
    } on DioException catch (error) {
      throw MessageException(
        error.message ?? XboardStrings.current.networkError,
      );
    }
  }
}

final xboardApi = XboardApi();
