import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AppStorage {
  static const _kToken = "token";
  static const _kUserName = "user_name";
  static const _kUserEmail = "user_email";
  static const _kSaved = "saved_news";

  static Future<void> saveAuth({
    required String token,
    String? name,
    String? email,
  }) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kToken, token);
    if (name != null) await sp.setString(_kUserName, name);
    if (email != null) await sp.setString(_kUserEmail, email);
  }

  static Future<String?> getToken() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString(_kToken);
  }

  static Future<Map<String, String?>> getUser() async {
    final sp = await SharedPreferences.getInstance();
    return {
      "name": sp.getString(_kUserName),
      "email": sp.getString(_kUserEmail),
    };
  }

  static Future<void> clearAuth() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_kToken);
    await sp.remove(_kUserName);
    await sp.remove(_kUserEmail);
  }

  static Future<List<Map<String, dynamic>>> loadSaved() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_kSaved);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List decoded = jsonDecode(raw);
      return decoded.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveSaved(List<Map<String, dynamic>> items) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kSaved, jsonEncode(items));
  }
}