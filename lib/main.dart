// lib/main.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const NewsApp());
}

// ======================= CONFIG =======================
const String kBaseUrl = "https://news-api-production-1fe4.up.railway.app/api";

Uri _u(String path, [Map<String, dynamic>? q]) {
  return Uri.parse("$kBaseUrl$path").replace(
    queryParameters: q?.map((k, v) => MapEntry(k, v.toString())),
  );
}

// ======================= STORAGE =======================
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

// ======================= API SERVICE =======================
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
          (bool ok, String message, String? token, Map<String, dynamic>? user)>
      register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final res = await http.post(
        _u("/register"),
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

      final msg =
          _readErrorMessage(decoded) ?? "Register failed (${res.statusCode})";
      return (false, msg, null, null);
    } catch (e) {
      return (false, "Register error: $e", null, null);
    }
  }

  static Future<
          (bool ok, String message, String? token, Map<String, dynamic>? user)>
      login({
    required String email,
    required String password,
  }) async {
    try {
      final res = await http.post(
        _u("/login"),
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

      final msg =
          _readErrorMessage(decoded) ?? "Login failed (${res.statusCode})";
      return (false, msg, null, null);
    } catch (e) {
      return (false, "Login error: $e", null, null);
    }
  }

  static Future<List<Map<String, dynamic>>> getNews() async {
    final res = await http.get(_u("/news"), headers: await _headersAutoAuth());
    final decoded = _safeDecode(res.body);
    final list = extractList(decoded);
    return list.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<List<Map<String, dynamic>>> getCategories() async {
    final res =
        await http.get(_u("/categories"), headers: await _headersAutoAuth());
    final decoded = _safeDecode(res.body);
    final list = extractList(decoded);
    return list.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<List<Map<String, dynamic>>> getSlides() async {
    final res =
        await http.get(_u("/slides"), headers: await _headersAutoAuth());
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
          if (firstVal is List && firstVal.isNotEmpty) {
            return firstVal.first.toString();
          }
          return firstVal?.toString();
        }
      }
    }
    return null;
  }
}

// ================= GLOBAL SAVED NEWS MANAGER (PERSISTED) =================
class SavedNewsManager {
  static final SavedNewsManager _instance = SavedNewsManager._internal();
  factory SavedNewsManager() => _instance;
  SavedNewsManager._internal();

  final List<Map<String, dynamic>> _saved = [];
  final List<VoidCallback> _listeners = [];
  bool _loaded = false;

  List<Map<String, dynamic>> get saved => List.unmodifiable(_saved);

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    final items = await AppStorage.loadSaved();
    _saved
      ..clear()
      ..addAll(items);
  }

  bool isSaved(dynamic id) => _saved.any((n) => n["id"] == id);

  Future<void> toggle(Map<String, dynamic> news) async {
    await ensureLoaded();
    if (isSaved(news["id"])) {
      _saved.removeWhere((n) => n["id"] == news["id"]);
    } else {
      _saved.add(Map<String, dynamic>.from(news));
    }
    await AppStorage.saveSaved(_saved);
    for (final cb in _listeners) cb();
  }

  void addListener(VoidCallback cb) => _listeners.add(cb);
  void removeListener(VoidCallback cb) => _listeners.remove(cb);
}

// ================= UI HELPERS (STYLE ONLY) =================
class AppUI {
  static const double radius = 18;

  static InputDecoration input(String label,
      {String? hint, Widget? prefix, Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: prefix,
      suffixIcon: suffix,
      filled: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(radius)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: const BorderSide(width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  static BoxDecoration softCard(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return BoxDecoration(
      color: cs.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.grey.shade200),
      boxShadow: [
        BoxShadow(
          blurRadius: 18,
          offset: const Offset(0, 8),
          color: Colors.black.withOpacity(0.05),
        ),
      ],
    );
  }
}

// ================= APP ROOT =================
class NewsApp extends StatelessWidget {
  const NewsApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF2A6DF4);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "News Hub",
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        scaffoldBackgroundColor: const Color(0xFFF7F8FB),
        appBarTheme: AppBarTheme(
          centerTitle: true,
          scrolledUnderElevation: 0,
          backgroundColor: const Color(0xFFF7F8FB),
          surfaceTintColor: Colors.transparent,
          titleTextStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Colors.black,
          ),
          iconTheme: const IconThemeData(color: Colors.black),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

// ================= SPLASH =================
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () async {
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const AuthGate(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              cs.primary,
              cs.primaryContainer,
            ],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.newspaper_rounded, size: 112, color: Colors.white),
            SizedBox(height: 18),
            Text(
              "NEWS HUB",
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                color: Colors.white,
              ),
            ),
            SizedBox(height: 6),
            Text(
              "Stay informed, stay ahead",
              style: TextStyle(color: Colors.white70),
            ),
            SizedBox(height: 28),
            SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= AUTH GATE =================
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _loading = true;
  bool _authed = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final token = await AppStorage.getToken();
    setState(() {
      _authed = token != null && token.isNotEmpty;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _authed ? const MainNavigationScreen() : const LoginScreen();
  }
}

// ================= MAIN NAV =================
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _index = 0;

  final _pages = const [
    NewsHomeScreen(),
    ExploreScreen(),
    SavedScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          height: 70,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: "Home",
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: "Explore",
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmark_border),
              selectedIcon: Icon(Icons.bookmark),
              label: "Saved",
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: "Profile",
            ),
          ],
        ),
      ),
    );
  }
}

// ================= AUTH SCREENS =================
// ================= AUTH SCREENS (UPDATED ONLY) =================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  bool _loading = false;
  bool _showPw = false;

  Future<void> _doLogin() async {
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    final (ok, msg, token, user) = await ApiService.login(
      email: _emailCtrl.text,
      password: _pwCtrl.text,
    );

    setState(() => _loading = false);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      return;
    }

    if (token != null && token.isNotEmpty) {
      await AppStorage.saveAuth(
        token: token,
        name: user?["name"]?.toString(),
        email: user?["email"]?.toString(),
      );
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _pwCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                Icon(
                  Icons.newspaper_rounded,
                  size: 70,
                  color: cs.primary,
                ),

                const SizedBox(height: 10),

                const Text(
                  "News Hub",
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  "Login to continue",
                  style: TextStyle(
                    color: Colors.grey.shade600,
                  ),
                ),

                const SizedBox(height: 28),

                // Login Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: AppUI.softCard(context),
                  child: Column(
                    children: [
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: AppUI.input(
                          "Email",
                          prefix: const Icon(Icons.mail_outline),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _pwCtrl,
                        obscureText: !_showPw,
                        decoration: AppUI.input(
                          "Password",
                          prefix: const Icon(Icons.lock_outline),
                          suffix: IconButton(
                            onPressed: () => setState(() => _showPw = !_showPw),
                            icon: Icon(
                              _showPw ? Icons.visibility_off : Icons.visibility,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 52,
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _loading ? null : _doLogin,
                          child: _loading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  "Login",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account?",
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      ),
                      child: const Text("Create one"),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _loading = false;
  bool _showPassword = false;

  bool _looksValidPassword(String p) {
    if (p.length < 8) return false;
    final hasLower = RegExp(r"[a-z]").hasMatch(p);
    final hasUpper = RegExp(r"[A-Z]").hasMatch(p);
    final hasNumber = RegExp(r"\d").hasMatch(p);
    return hasLower && hasUpper && hasNumber;
  }

  Future<void> register() async {
    FocusScope.of(context).unfocus();

    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final pw = _passwordController.text;
    final cpw = _confirmPasswordController.text;

    if (name.isEmpty || username.isEmpty || email.isEmpty || pw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields")),
      );
      return;
    }

    if (!_looksValidPassword(pw)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Password must be 8+ chars and include Uppercase, Lowercase, Number.",
          ),
        ),
      );
      return;
    }

    if (pw != cpw) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Passwords do not match")),
      );
      return;
    }

    setState(() => _loading = true);

    final (ok, msg, token, user) = await ApiService.register(
      name: name,
      username: username,
      email: email,
      password: pw,
    );

    setState(() => _loading = false);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      return;
    }

    if (token != null && token.isNotEmpty) {
      await AppStorage.saveAuth(
        token: token,
        name: user?["name"]?.toString(),
        email: user?["email"]?.toString(),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
        (_) => false,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Register Success")),
      );
    } else {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Register Success. Please login.")),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text("Create account")),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            // Top hint card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cs.primary.withOpacity(0.15)),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified_user_outlined, color: cs.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Create your account to save news and explore faster.",
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Form card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppUI.softCard(context),
              child: Column(
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: AppUI.input(
                      "Name",
                      hint: "Your full name",
                      prefix: const Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _usernameController,
                    decoration: AppUI.input(
                      "Username",
                      hint: "example: john_doe",
                      prefix: const Icon(Icons.alternate_email),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: AppUI.input(
                      "Email",
                      hint: "example@gmail.com",
                      prefix: const Icon(Icons.mail_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passwordController,
                    obscureText: !_showPassword,
                    decoration: AppUI.input(
                      "Password",
                      hint: "8+ chars, Aa, 1",
                      prefix: const Icon(Icons.lock_outline),
                      suffix: IconButton(
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                        icon: Icon(_showPassword
                            ? Icons.visibility_off
                            : Icons.visibility),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirmPasswordController,
                    obscureText: !_showPassword,
                    decoration: AppUI.input(
                      "Confirm Password",
                      hint: "Repeat password",
                      prefix: const Icon(Icons.check_circle_outline),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // password rules text
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Password rules: 8+ characters, uppercase, lowercase, and number.",
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  SizedBox(
                    height: 52,
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _loading ? null : register,
                      child: _loading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              "Create Account",
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Back to login
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("Already have an account?",
                    style: TextStyle(color: Colors.grey.shade700)),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Login"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ================= BOOKMARK BUTTON =================
class BookmarkButton extends StatefulWidget {
  final Map<String, dynamic> news;
  const BookmarkButton({super.key, required this.news});

  @override
  State<BookmarkButton> createState() => _BookmarkButtonState();
}

class _BookmarkButtonState extends State<BookmarkButton>
    with SingleTickerProviderStateMixin {
  final SavedNewsManager _manager = SavedNewsManager();
  late AnimationController _anim;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _scale = Tween<double>(begin: 1.0, end: 1.18)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _manager.addListener(_onChanged);
    _manager.ensureLoaded().then((_) => mounted ? setState(() {}) : null);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _manager.removeListener(_onChanged);
    _anim.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    await _anim.forward();
    await _anim.reverse();
    await _manager.toggle(widget.news);

    final saved = _manager.isSaved(widget.news["id"]);
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(saved ? "Saved!" : "Removed from saved"),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = _manager.isSaved(widget.news["id"]);
    final cs = Theme.of(context).colorScheme;

    return ScaleTransition(
      scale: _scale,
      child: IconButton(
        onPressed: _tap,
        icon: Icon(
          saved ? Icons.bookmark : Icons.bookmark_border,
          color: saved ? cs.primary : Colors.grey.shade700,
        ),
      ),
    );
  }
}

// ================= NEWS CARD (MODERN) =================
class NewsCard extends StatelessWidget {
  final Map<String, dynamic> news;
  const NewsCard({super.key, required this.news});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final img = (news["image"] ??
            news["image_url"] ??
            news["thumbnail"] ??
            news["photo"] ??
            "")
        .toString();

    final category = news["category"];
    final catName =
        (category is Map) ? (category["name"] ?? "").toString() : "";

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: AppUI.softCard(context),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppUI.radius),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => NewsDetailScreen(news: news)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    img.isNotEmpty
                        ? img
                        : "https://picsum.photos/seed/${news["id"] ?? "n"}/160/160",
                    width: 96,
                    height: 96,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 96,
                      height: 96,
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.broken_image),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (catName.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: cs.primary.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            catName,
                            style: TextStyle(
                              color: cs.primary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        (news["title"] ?? "No Title").toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15.5,
                          height: 1.22,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        (news["description"] ?? "").toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: BookmarkButton(news: news),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ================= HOME =================
class NewsHomeScreen extends StatefulWidget {
  const NewsHomeScreen({super.key});
  @override
  State<NewsHomeScreen> createState() => _NewsHomeScreenState();
}

class _NewsHomeScreenState extends State<NewsHomeScreen> {
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _news = [];
  List<Map<String, dynamic>> _slides = [];

  bool _loadingCat = true;
  bool _loadingNews = true;
  bool _loadingSlides = true;

  String _selectedCategory = "All";

  int _currentSlide = 0;
  late PageController _page;
  Timer? _slideTimer;

  @override
  void initState() {
    super.initState();
    _page = PageController();
    _loadAll();
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _page.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([_loadSlides(), _loadCategories(), _loadNews()]);
    _startAutoSlide();
  }

  void _startAutoSlide() {
    _slideTimer?.cancel();
    if (_slides.isEmpty) return;
    _slideTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || _slides.isEmpty) return;
      final next = (_currentSlide + 1) % _slides.length;
      _page.animateToPage(
        next,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _loadSlides() async {
    setState(() => _loadingSlides = true);
    try {
      final items = await ApiService.getSlides();
      setState(() {
        _slides = items;
        _loadingSlides = false;
      });
    } catch (_) {
      setState(() => _loadingSlides = false);
    }
  }

  Future<void> _loadCategories() async {
    setState(() => _loadingCat = true);
    try {
      final items = await ApiService.getCategories();
      final list = <Map<String, dynamic>>[
        {"name": "All"},
        ...items,
      ];
      setState(() {
        _categories = list;
        _loadingCat = false;
      });
    } catch (_) {
      setState(() => _loadingCat = false);
    }
  }

  Future<void> _loadNews() async {
    setState(() => _loadingNews = true);
    try {
      final items = await ApiService.getNews();
      setState(() {
        _news = items;
        _loadingNews = false;
      });
    } catch (_) {
      setState(() => _loadingNews = false);
    }
  }

  Widget _slideshow() {
    if (_loadingSlides) {
      return const SizedBox(
        height: 190,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_slides.isEmpty) {
      return Container(
        height: 180,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(AppUI.radius),
        ),
        child: const Center(
          child: Text("No slides", style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          SizedBox(
            height: 190,
            child: PageView.builder(
              controller: _page,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _currentSlide = i),
              itemBuilder: (_, i) {
                final s = _slides[i];
                final img = (s["image"] ??
                        s["image_url"] ??
                        s["thumbnail"] ??
                        s["photo"] ??
                        "")
                    .toString();
                final title = (s["title"] ?? s["name"] ?? "").toString();

                return ClipRRect(
                  borderRadius: BorderRadius.circular(AppUI.radius),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        img.isNotEmpty
                            ? img
                            : "https://picsum.photos/seed/slide$i/900/500",
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            Container(color: Colors.blueGrey.shade200),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withOpacity(0.72),
                                Colors.transparent
                              ],
                            ),
                          ),
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _slides.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: _currentSlide == i ? 18 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _currentSlide == i
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoriesBar() {
    if (_loadingCat) {
      return const SizedBox(
        height: 52,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_categories.isEmpty) return const SizedBox(height: 52);

    final cs = Theme.of(context).colorScheme;

    return SizedBox(
      height: 60,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        itemCount: _categories.length,
        itemBuilder: (_, i) {
          final name = (_categories[i]["name"] ?? "Unknown").toString();
          final selected = name == _selectedCategory;

          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              label: Text(name),
              selected: selected,
              labelStyle: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? cs.onPrimary : Colors.black87,
              ),
              selectedColor: cs.primary,
              backgroundColor: cs.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
                side: BorderSide(color: Colors.grey.shade200),
              ),
              onSelected: (_) => setState(() => _selectedCategory = name),
            ),
          );
        },
      ),
    );
  }

  List<Map<String, dynamic>> get _filteredNews {
    if (_selectedCategory == "All") return _news;
    return _news.where((n) {
      final cat = n["category"];
      final catName = (cat is Map) ? (cat["name"] ?? "").toString() : "";
      return catName == _selectedCategory;
    }).toList();
  }

  Widget _newsList() {
    if (_loadingNews) {
      return const Expanded(child: Center(child: CircularProgressIndicator()));
    }
    final items = _filteredNews;
    if (items.isEmpty) {
      return const Expanded(child: Center(child: Text("No news")));
    }

    return Expanded(
      child: RefreshIndicator(
        onRefresh: _loadNews,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          itemCount: items.length,
          itemBuilder: (_, i) => NewsCard(news: items[i]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(
      //   title: const Text("News Hub"),
      //   actions: [
      //     IconButton(
      //       tooltip: "Refresh",
      //       onPressed: _loadAll,
      //       icon: const Icon(Icons.refresh),
      //     )
      //   ],
      // ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            _slideshow(),
            const SizedBox(height: 8),
            _categoriesBar(),
            _newsList(),
          ],
        ),
      ),
    );
  }
}

// ================= NEWS DETAIL =================
class NewsDetailScreen extends StatelessWidget {
  final Map<String, dynamic> news;
  const NewsDetailScreen({super.key, required this.news});

  @override
  Widget build(BuildContext context) {
    final img = (news["image"] ??
            news["image_url"] ??
            news["thumbnail"] ??
            news["photo"] ??
            "")
        .toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Detail"),
        actions: [BookmarkButton(news: news)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppUI.radius),
            child: Image.network(
              img.isNotEmpty
                  ? img
                  : "https://picsum.photos/seed/detail/900/450",
              height: 240,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 240,
                color: Colors.grey.shade200,
                child: const Icon(Icons.image_not_supported, size: 64),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            (news["title"] ?? "No title").toString(),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            (news["content"] ?? news["description"] ?? "No content").toString(),
            style: const TextStyle(fontSize: 16, height: 1.55),
          ),
        ],
      ),
    );
  }
}

// ================= EXPLORE =================
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  List<Map<String, dynamic>> _news = [];
  List<Map<String, dynamic>> _filtered = [];
  bool _loading = true;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final items = await ApiService.getNews();
      setState(() {
        _news = items;
        _filtered = items;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  void _onSearch(String q) {
    final query = q.toLowerCase();
    setState(() {
      _filtered = _news.where((n) {
        final t = (n["title"] ?? "").toString().toLowerCase();
        return t.contains(query);
      }).toList();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      // appBar: AppBar(title: const Text("Explore")),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: _onSearch,
                decoration: AppUI.input(
                  "Search",
                  hint: "Search news...",
                  prefix: const Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: GridView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  itemCount: _filtered.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.74,
                  ),
                  itemBuilder: (_, i) {
                    final n = _filtered[i];
                    final img = (n["image"] ??
                            n["image_url"] ??
                            n["thumbnail"] ??
                            n["photo"] ??
                            "")
                        .toString();

                    return InkWell(
                      borderRadius: BorderRadius.circular(AppUI.radius),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NewsDetailScreen(news: n),
                        ),
                      ),
                      child: Container(
                        decoration: AppUI.softCard(context),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AspectRatio(
                              aspectRatio: 16 / 10,
                              child: Image.network(
                                img.isNotEmpty
                                    ? img
                                    : "https://picsum.photos/seed/ex$i/600/350",
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.broken_image),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                              child: Text(
                                (n["title"] ?? "No title").toString(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(6, 0, 6, 2),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: cs.primary.withOpacity(0.10),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      "Read",
                                      style: TextStyle(
                                        color: cs.primary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  BookmarkButton(news: n),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= SAVED =================
class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  final _manager = SavedNewsManager();

  @override
  void initState() {
    super.initState();
    _manager.addListener(_changed);
    _manager.ensureLoaded().then((_) => mounted ? setState(() {}) : null);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _manager.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _manager.saved;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Saved"),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              tooltip: "Clear all",
              onPressed: () async {
                for (final n in List<Map<String, dynamic>>.from(items)) {
                  await _manager.toggle(n);
                }
              },
              icon: const Icon(Icons.delete_outline),
            )
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Text(
                "No saved news yet",
                style: TextStyle(color: Colors.grey.shade700),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (_, i) => NewsCard(news: items[i]),
            ),
    );
  }
}

// ================= PROFILE =================
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _name;
  String? _email;
  bool _loading = true;

  final _savedManager = SavedNewsManager();

  @override
  void initState() {
    super.initState();
    _load();
    _savedManager.addListener(_refresh);
    _savedManager.ensureLoaded();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _savedManager.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _load() async {
    final u = await AppStorage.getUser();
    setState(() {
      _name = u["name"] ?? "User";
      _email = u["email"] ?? "No email";
      _loading = false;
    });
  }

  Future<void> _logout() async {
    await AppStorage.clearAuth();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Widget _statCard({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
  }) {
    final cs = Theme.of(context).colorScheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              blurRadius: 18,
              offset: const Offset(0, 8),
              color: Colors.black.withOpacity(0.04),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: cs.primary.withOpacity(0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: cs.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _tile({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Color? iconColor,
  }) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: (iconColor ?? cs.primary).withOpacity(0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: iconColor ?? cs.primary),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: subtitle == null
            ? null
            : Text(subtitle, style: TextStyle(color: Colors.grey.shade700)),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final savedCount = _savedManager.saved.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
        actions: [
          IconButton(
            tooltip: "Refresh",
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                children: [
                  // ===== Header Card =====
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [cs.primary, cs.primaryContainer],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          blurRadius: 22,
                          offset: const Offset(0, 10),
                          color: cs.primary.withOpacity(0.18),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.25),
                            ),
                          ),
                          child: const Icon(Icons.person,
                              color: Colors.white, size: 34),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _name ?? "User",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _email ?? "No email",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ===== Stats Row =====
                  Row(
                    children: [
                      _statCard(
                        context: context,
                        icon: Icons.bookmark_rounded,
                        label: "Saved",
                        value: "$savedCount",
                      ),
                      const SizedBox(width: 12),
                      _statCard(
                        context: context,
                        icon: Icons.verified_user_rounded,
                        label: "Account",
                        value: "Active",
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // ===== Menu Tiles =====
                  _tile(
                    context: context,
                    icon: Icons.bookmark,
                    title: "Saved News",
                    subtitle: "View your bookmarked articles",
                    onTap: () {
                      // optional: switch to saved tab instead
                      // Navigator.push(context, MaterialPageRoute(builder: (_) => const SavedScreen()));
                    },
                  ),
                  _tile(
                    context: context,
                    icon: Icons.lock_outline,
                    title: "Security",
                    subtitle: "Password rules & login info",
                    onTap: () {},
                  ),
                  _tile(
                    context: context,
                    icon: Icons.info_outline,
                    title: "About",
                    subtitle: "App version & information",
                    onTap: () {},
                  ),

                  const SizedBox(height: 14),

                  // ===== Logout Button =====
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.error,
                        foregroundColor: cs.onError,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: _logout,
                      icon: const Icon(Icons.logout),
                      label: const Text(
                        "Logout",
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
