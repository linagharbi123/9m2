import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../theme_provider.dart';
import 'login_screen.dart';
import 'privacy_policy_page.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreedToPrivacyPolicy = false;

  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isLoading = false;

  // ⚠️ Messages d’erreur pour chaque champ
  String? _fullNameError;
  String? _emailError;
  String? _passwordError;
  String? _confirmPasswordError;
  String? _generalError; // Erreur générale (ex: credentials déjà utilisés)

  // ✅ Fonction de validation du mot de passe (sans caractères spéciaux)
  bool _isPasswordValid(String password) {
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    final hasLowercase = RegExp(r'[a-z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);
    final hasMinLength = password.length >= 8;

    // ❌ Supprimé : hasSpecialChar
    return hasUppercase && hasLowercase && hasNumber && hasMinLength;
  }

  Future<void> _registerUser() async {
    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    // ✅ Réinitialiser les erreurs
    setState(() {
      _fullNameError = null;
      _emailError = null;
      _passwordError = null;
      _confirmPasswordError = null;
      _generalError = null;
    });

    bool hasError = false;

    // ✅ Validation des champs
    if (fullName.isEmpty) {
      _fullNameError = "Please enter your full name";
      hasError = true;
    } else if (fullName.length < 4) {
      _fullNameError = "Full name must be at least 4 characters";
      hasError = true;
    }

    if (email.isEmpty) {
      _emailError = "Please enter your email";
      hasError = true;
    } else if (!email.contains('@') || !email.contains('.')) {
      _emailError = "Please enter a valid email address";
      hasError = true;
    }

    if (password.isEmpty) {
      _passwordError = "Please enter a password";
      hasError = true;
    } else if (!_isPasswordValid(password)) {
      _passwordError = "Password must contain upper, lower, number and at least 8 characters";
      hasError = true;
    }

    if (confirmPassword.isEmpty) {
      _confirmPasswordError = "Please confirm your password";
      hasError = true;
    } else if (password != confirmPassword) {
      _confirmPasswordError = "Passwords do not match";
      hasError = true;
    }

    if (!_agreedToPrivacyPolicy) {
      _generalError = "Please agree to the Privacy Policy to continue.";
      hasError = true;
    }

    // ✅ Si erreur → on arrête
    if (hasError) {
      setState(() {});
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await http.post(
        Uri.parse('https://www.9m2.coffee/register-mobile'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "email": email,
          "full_name": fullName,
          "password": password,
        }),
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception("Request timeout. Please check your internet connection.");
        },
      );

      print("✅ Réponse reçue : ${response.statusCode}");
      print("📦 Body : ${response.body}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        // ✅ Succès
        if (!mounted) return;
        Future.delayed(const Duration(seconds: 1), () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
          );
        });
      } else {
        // ❌ Erreur API (ex: email/credentials déjà utilisés)
        String errorMessage = "An error occurred. Please try again.";
        try {
          final data = jsonDecode(response.body);
          if (data is Map<String, dynamic>) {
            errorMessage = (data['message'] ?? data['error'] ?? data['detail'] ?? data['msg'] ?? '').toString();
            if (data['email'] != null) {
              final emailErr = data['email'];
              errorMessage = emailErr is List ? (emailErr.isNotEmpty ? emailErr.first.toString() : errorMessage) : emailErr.toString();
            }
            if (errorMessage.isEmpty) errorMessage = "An error occurred. Please try again.";
          }
        } catch (_) {
          if (response.statusCode == 400 || response.statusCode == 409 || response.statusCode == 422) {
            errorMessage = "This email is already registered. Please use different credentials or log in.";
          }
        }
        // Message spécifique pour credentials déjà utilisés
        final bodyLower = response.body.toLowerCase();
        if (bodyLower.contains('already') || bodyLower.contains('exist') || bodyLower.contains('registered') || bodyLower.contains('taken') || bodyLower.contains('used')) {
          errorMessage = "These credentials are already in use. Please use different credentials or log in.";
        }
        if (mounted) {
          setState(() {
            _isLoading = false;
            _emailError = errorMessage;
          });
        }
        return;
      }
    } catch (e) {
      print("Erreur lors de l'inscription : $e");
      if (mounted) {
        setState(() {
          _generalError = "Connection error. Please check your internet and try again.";
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black87);
    final hintColor = isDark ? Colors.grey.shade600 : Colors.grey;
    final borderColor = isDark ? Colors.grey.shade700 : Colors.grey.shade400;
    final primaryColor = theme.colorScheme.primary;
    final fillColor = theme.cardColor;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('Sign up'),
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: theme.appBarTheme.foregroundColor),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
          ),
        ),

        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        if (_generalError != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: isDark ? Colors.red.shade900.withOpacity(0.3) : Colors.red.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.red.shade300),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.error_outline, color: Colors.red.shade400, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _generalError!,
                                      style: TextStyle(color: Colors.red.shade400, fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        _buildTextField(
                          label: "Full Name",
                          hint: "Your Full Name",
                          controller: _fullNameController,
                          errorText: _fullNameError,
                          textColor: textColor,
                          hintColor: hintColor,
                          borderColor: borderColor,
                          fillColor: fillColor,
                          primaryColor: primaryColor,
                        ),
                        const SizedBox(height: 16),

                        _buildTextField(
                          label: "Email",
                          hint: "Your Email",
                          controller: _emailController,
                          errorText: _emailError,
                          textColor: textColor,
                          hintColor: hintColor,
                          borderColor: borderColor,
                          fillColor: fillColor,
                          primaryColor: primaryColor,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),

                        _buildPasswordField(
                          label: "Password",
                          hint: "Password",
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          toggle: () => setState(() => _obscurePassword = !_obscurePassword),
                          errorText: _passwordError,
                          textColor: textColor,
                          hintColor: hintColor,
                          borderColor: borderColor,
                          fillColor: fillColor,
                          primaryColor: primaryColor,
                        ),
                        const SizedBox(height: 16),

                        _buildPasswordField(
                          label: "Confirm Password",
                          hint: "Re-enter Password",
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          toggle: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                          errorText: _confirmPasswordError,
                          textColor: textColor,
                          hintColor: hintColor,
                          borderColor: borderColor,
                          fillColor: fillColor,
                          primaryColor: primaryColor,
                        ),
                        const SizedBox(height: 16),
                        // App Store 5.1.1: Consent to Privacy Policy before data collection
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: Checkbox(
                                  value: _agreedToPrivacyPolicy,
                                  onChanged: (v) => setState(() => _agreedToPrivacyPolicy = v ?? false),
                                  activeColor: primaryColor,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const PrivacyPolicyPage()),
                                  ),
                                  child: RichText(
                                    text: TextSpan(
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: textColor.withOpacity(0.9),
                                        height: 1.4,
                                      ),
                                      children: [
                                        const TextSpan(text: "I agree to the "),
                                        TextSpan(
                                          text: "Privacy Policy",
                                          style: TextStyle(
                                            color: primaryColor,
                                            fontWeight: FontWeight.w600,
                                            decoration: TextDecoration.underline,
                                          ),
                                        ),
                                        const TextSpan(text: " and consent to the collection and use of my data as described."),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),

                Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _registerUser,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text(
                          'Sign up',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Already have an account? ",
                          style: TextStyle(color: textColor.withOpacity(0.8)),
                        ),
                        GestureDetector(
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (context) => const LoginScreen()),
                            );
                          },
                          child: Text(
                            'Log in',
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    String? errorText,
    required Color textColor,
    required Color hintColor,
    required Color borderColor,
    required Color fillColor,
    required Color primaryColor,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: textColor)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: TextStyle(color: textColor),
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(errorText, style: const TextStyle(color: Colors.red, fontSize: 12)),
          ),
      ],
    );
  }

  Widget _buildPasswordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback toggle,
    String? errorText,
    required Color textColor,
    required Color hintColor,
    required Color borderColor,
    required Color fillColor,
    required Color primaryColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: textColor)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            hintText: hint,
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
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            suffixIcon: IconButton(
              icon: Icon(
                obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: hintColor,
              ),
              onPressed: toggle,
            ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text(errorText, style: const TextStyle(color: Colors.red, fontSize: 12)),
          ),
      ],
    );
  }
}
