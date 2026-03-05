import 'package:flutter/material.dart';
import '../core/api_service.dart';
import '../core/storage.dart';
import '../ui/app_ui.dart';
import 'main_navigation_screen.dart';
import 'register_screen.dart';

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
                Icon(Icons.newspaper_rounded, size: 70, color: cs.primary),
                const SizedBox(height: 10),
                const Text(
                  "News Hub",
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text("Login to continue", style: TextStyle(color: Colors.grey.shade600)),
                const SizedBox(height: 28),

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
                            icon: Icon(_showPw ? Icons.visibility_off : Icons.visibility),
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
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text("Login", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Don't have an account?", style: TextStyle(color: Colors.grey.shade700)),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const RegisterScreen()),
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