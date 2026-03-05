import 'dart:convert';
import 'package:http/http.dart' as http;

import 'config.dart';
import 'storage.dart';

class ApiService {
  static Future<Map<String, String>> _headers({bool auth = false}) async {
    final h = <String, String>{
      "Accept": "application/json",
      "Content-Type": "application/json",
    };
    if (auth) {
      final token = await AppStorage.getToken();
      if (token != null && token.isNotEmpty) {
        h["Authorization"] = "Bearer $token";
      }
    }
    return h;
  }

  static Future<Map<String, String>> _headersAutoAuth() async {
    final token = await AppStorage.getToken();
    final h = <String, String>{
      "Accept": "application/json",
      "Content-Type": "application/json",
    };
    if (token != null && token.isNotEmpty) {
      h["Authorization"] = "Bearer $token";
    }
    return h;
  }

  static List<dynamic> extractList(dynamic decoded) {
    if (decoded is List) return decoded;
    if (decoded is Map && decoded["data"] is List) return decoded["data"];
    return [];
  }

  static dynamic extractToken(dynamic decoded) {
    if (decoded is Map) {
      return decoded["token"] ??
          decoded["access_token"] ??
          decoded["data"]?["token"];
    }
    return null;
  }

  static Map<String, dynamic>? extractUser(dynamic decoded) {
    if (decoded is Map) {
      final u = decoded["user"] ?? decoded["data"]?["user"];
      if (u is Map) return Map<String, dynamic>.from(u);
    }
    return null;
  }

  static Future<
      (bool ok, String message, String? token, Map<String, dynamic>? user)> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final res = await http.post(
        u("/register"),
        headers: await _headers(),
        body: jsonEncode({
          "name": name.trim(),
          "username": username.trim(),
          "email": email.trim(),
          "password": password,
          "password_confirmation": password,
        }),
      );

      final decoded = _safeDecode(res.body);
      if (res.statusCode == 200 || res.statusCode == 201) {
        final token = extractToken(decoded)?.toString();
        final user = extractUser(decoded);
        return (true, "Register success", token, user);
      }

      final msg = _readErrorMessage(decoded) ?? "Register failed (${res.statusCode})";
      return (false, msg, null, null);
    } catch (e) {
      return (false, "Register error: $e", null, null);
    }
  }

  static Future<
      (bool ok, String message, String? token, Map<String, dynamic>? user)> login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await http.post(
        u("/login"),
        headers: await _headers(),
        body: jsonEncode({
          "email": email.trim(),
          "password": password,
        }),
      );

      final decoded = _safeDecode(res.body);
      if (res.statusCode == 200) {
        final token = extractToken(decoded)?.toString();
        final user = extractUser(decoded);
        return (true, "Login success", token, user);
      }

      final msg = _readErrorMessage(decoded) ?? "Login failed (${res.statusCode})";
      return (false, msg, null, null);
    } catch (e) {
      return (false, "Login error: $e", null, null);
    }
  }

  static Future<List<Map<String, dynamic>>> getNews() async {
    final res = await http.get(u("/news"), headers: await _headersAutoAuth());
    final decoded = _safeDecode(res.body);
    final list = extractList(decoded);
    return list.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<List<Map<String, dynamic>>> getCategories() async {
    final res = await http.get(u("/categories"), headers: await _headersAutoAuth());
    final decoded = _safeDecode(res.body);
    final list = extractList(decoded);
    return list.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<List<Map<String, dynamic>>> getSlides() async {
    final res = await http.get(u("/slides"), headers: await _headersAutoAuth());
    final decoded = _safeDecode(res.body);
    final list = extractList(decoded);
    return list.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static dynamic _safeDecode(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return {"message": body};
    }
  }

  static String? _readErrorMessage(dynamic decoded) {
    if (decoded is Map) {
      if (decoded["message"] is String) return decoded["message"];
      if (decoded["errors"] is Map) {
        final errors = decoded["errors"] as Map;
        if (errors.isNotEmpty) {
          final firstKey = errors.keys.first;
          final firstVal = errors[firstKey];
          if (firstVal is List && firstVal.isNotEmpty) return firstVal.first.toString();
          return firstVal?.toString();
        }
      }
    }
    return null;
  }
}