import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/auth_service.dart';
import '../services/push_notification_service.dart';
import '../services/user_service.dart';
import 'signup_screen.dart';
import 'home_screen.dart'; // page après connexion

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _obscurePassword = true;
  bool _isLoading = false;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    print("🔹 Tentative de login...");
    print("📧 Email : $email");
    print("🔑 Password : ${password.isNotEmpty ? '***' : '(vide)'}");

    if (email.isEmpty || password.isEmpty) {
      _showMessage("Please enter both email and password");
      print("❌ Erreur : email ou mot de passe vide");
      return;
    }

    setState(() => _isLoading = true);

    try {
      print("🌐 Envoi de la requête vers l’API...");
      final response = await http.post(
        Uri.parse('https://www.9m2.coffee/api/login_check'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "username": email,
          "password": password,
        }),
      );

      print("✅ Réponse reçue : ${response.statusCode}");
      print("📦 Body : ${response.body}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        print("🟢 Connexion réussie !");
        print("🔐 Token : ${data["token"]?.substring(0, 50)}...");
        print("🔁 Refresh Token : ${data["refresh_token"]?.substring(0, 50)}...");

        await AuthService.saveTokens(
          data["token"] as String,
          data["refresh_token"] as String,
        );
        await PushNotificationService.registerDevice();

        print("💾 Tokens enregistrés via AuthService");

        // ✅ Essayer de charger l'image de profil depuis l'API
        try {
          final profileImage = await UserService.loadProfileImageFromAPI();
          if (profileImage != null) {
            print('📸 Image de profil chargée depuis l\'API');
          }
        } catch (e) {
          print('⚠️ Erreur lors du chargement de l\'image de profil: $e');
          // Ne pas bloquer la connexion si l'image ne charge pas
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      } else {
        print("❌ Erreur API (${response.statusCode})");
        try {
          final data = jsonDecode(response.body);
          print("⚠️ Réponse erreur : $data");
          _showMessage(data["message"] ?? data["error"] ?? "Invalid credentials");
        } catch (e) {
          _showMessage("Login failed (${response.statusCode}). Please try again.");
        }
      }
    } catch (e, stack) {
      print("🔥 Exception attrapée : $e");
      print("📜 Stacktrace : $stack");
      _showMessage("Erreur de connexion : $e");
    } finally {
      setState(() => _isLoading = false);
      print("⏹️ Fin du processus de login");
    }
  }

  // ✅ Popup stylisée arrondie (SnackBar)
  void _showMessage(String msg) {
    final theme = Theme.of(context);
    final background = theme.colorScheme.error.withOpacity(0.95);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: background,
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25), // arrondi à gauche et à droite
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor =
        theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black87);
    final hintColor = isDark ? Colors.grey.shade600 : Colors.grey;
    final borderColor = isDark ? Colors.grey.shade700 : Colors.grey.shade400;
    final fillColor = theme.cardColor;
    final primaryColor = theme.colorScheme.primary;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text('Log in', style: TextStyle(color: theme.appBarTheme.foregroundColor)),
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: theme.appBarTheme.foregroundColor),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),

                Text('Email',
                    style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: textColor)),
                const SizedBox(height: 8),
                TextField(
                  controller: _emailController,
                  style: TextStyle(color: textColor),
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: 'Your Email',
                    hintStyle: TextStyle(color: hintColor),
                    filled: true,
                    fillColor: fillColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: primaryColor, width: 2),
                    ),
                    contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  ),
                ),

                const SizedBox(height: 24),

                Text('Password',
                    style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: textColor)),
                const SizedBox(height: 8),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  style: TextStyle(color: textColor),
                  decoration: InputDecoration(
                    hintText: 'Password',
                    hintStyle: TextStyle(color: hintColor),
                    filled: true,
                    fillColor: fillColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: borderColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: primaryColor, width: 2),
                    ),
                    contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: hintColor,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),

                const Spacer(),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      shape:
                      RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                      'Log in',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Don’t have an account? ",
                        style: TextStyle(color: textColor.withOpacity(0.8))),
                    GestureDetector(
                      onTap: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const SignUpScreen()),
                      ),
                      child: Text('Sign up',
                          style: TextStyle(
                              color: primaryColor, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
