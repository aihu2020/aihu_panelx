import 'dart:convert';

import 'package:fl_clash/common/print.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'xboard_models.dart';

const _xboardSessionKey = 'xboard_session_v1';

class XboardStorage {
  const XboardStorage();

  Future<XboardSession?> loadSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_xboardSessionKey);
      if (raw == null || raw.isEmpty) {
        return null;
      }
      final decoded = json.decode(raw);
      if (decoded is! Map) {
        return null;
      }
      final session = XboardSession.fromJson(
        Map<String, Object?>.from(decoded),
      );
      return session.isValid ? session : null;
    } catch (error) {
      commonPrint.log(
        'xboard loadSession error: $error',
        logLevel: LogLevel.warning,
      );
      return null;
    }
  }

  Future<void> saveSession(XboardSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_xboardSessionKey, json.encode(session.toJson()));
  }

  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_xboardSessionKey);
  }
}

const xboardStorage = XboardStorage();
