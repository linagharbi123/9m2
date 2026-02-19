import 'package:flutter/material.dart';
import 'dart:convert';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import 'package:http/http.dart' as http;
import 'profile_page.dart';
import 'register_screen.dart';

class EditPasswordPage extends StatefulWidget {
  const EditPasswordPage({Key? key}) : super(key: key);

  @override
  State<EditPasswordPage> createState() => _EditPasswordPageState();
}

class _EditPasswordPageState extends State<EditPasswordPage> {
  bool _obscureOldPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  final FocusScopeNode _focusScopeNode = FocusScopeNode();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmNewPasswordController = TextEditingController();

  String? _token;

  @override
  void initState() {
    super.initState();
    _checkToken();
  }

  Future<void> _checkToken() async {
    final token = await AuthService.getAccessToken();
    if (!mounted) return;

    if (token == null) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const RegisterScreen()),
            (route) => false,
      );
      return;
    }
    setState(() => _token = token);
  }

  Future<void> _savePassword() async {
    if (!_formKey.currentState!.validate()) return;

    var request = http.MultipartRequest(
      'POST',
      Uri.parse('https://www.9m2.coffee/api/update-password-profile'),
    );

    request.headers['Authorization'] = 'Bearer $_token';

    request.fields['oldPassword'] = _oldPasswordController.text;
    request.fields['newPassword'] = _newPasswordController.text;
    request.fields['confirmPassword'] = _confirmNewPasswordController.text;

    try {
      final response = await request.send();
      final respStr = await response.stream.bytesToString();

      if (!mounted) return;

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(respStr);
        final message = jsonResponse['message'] ?? 'Password updated successfully!';

        _showModernDialog(
          title: "Success",
          message: message,
          icon: Icons.check_circle,
          color: const Color(0xFFB8D435),
          isSuccess: true,
        );
      } else {
        final errorMsg = json.decode(respStr)['message'] ?? 'The current password is incorrect';
        _showModernDialog(
          title: "Error",
          message: errorMsg,
          icon: Icons.error,
          color: Colors.orange,
          isSuccess: false,
        );
      }
    } catch (e) {
      _showModernDialog(
        title: "Network Error",
        message: "Please check your internet connection.",
        icon: Icons.wifi_off,
        color: Colors.red,
        isSuccess: false,
      );
    }
  }

  void _showModernDialog({
    required String title,
    required String message,
    required IconData icon,
    required Color color,
    required bool isSuccess,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 60, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: 10,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Contenu principal du popup
            Container(
              padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.8),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        if (isSuccess) {
                          Navigator.of(context).pop();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        "OK",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Cercle coloré (fond)
            Positioned(
              top: -35,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // Cercle blanc (devant) + icône
            Positioned(
              top: -30,
              child: Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: 32,
                    color: color,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final hintColor = isDark ? Colors.grey.shade600 : Colors.grey;
    final borderColor = isDark ? Colors.grey.shade700 : Colors.grey.shade400;
    final fillColor = theme.cardColor;
    final primaryColor = const Color(0xFFB8D435);

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: Image.asset(
              'assets/Vector.png',
              height: 20,
              width: 20,
              color: theme.appBarTheme.foregroundColor,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            "Change Password",
            style: TextStyle(
              color: theme.appBarTheme.foregroundColor,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
        ),

        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                onPressed: _savePassword,
                child: const Text(
                  "Save",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),

        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: FocusScope(
            node: _focusScopeNode,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel("Old Password", textColor),
                  _buildPasswordField(
                    controller: _oldPasswordController,
                    obscureText: _obscureOldPassword,
                    onPressed: () => setState(() => _obscureOldPassword = !_obscureOldPassword),
                    hintColor: hintColor,
                    fillColor: fillColor,
                    borderColor: borderColor,
                    primaryColor: primaryColor,
                    iconColor: textColor,
                    validator: (v) => v == null || v.isEmpty ? "Please enter your old password" : null,
                  ),
                  const SizedBox(height: 15),

                  _buildLabel("New Password", textColor),
                  _buildPasswordField(
                    controller: _newPasswordController,
                    obscureText: _obscureNewPassword,
                    onPressed: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                    hintColor: hintColor,
                    fillColor: fillColor,
                    borderColor: borderColor,
                    primaryColor: primaryColor,
                    iconColor: textColor,
                    validator: (v) {
                      if (v == null || v.isEmpty) return "Please enter your new password";
                      if (!RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)[A-Za-z\d]{8,}$').hasMatch(v)) {
                        return "Min 8 chars, include upper, lower & number";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),

                  _buildLabel("Confirm New Password", textColor),
                  _buildPasswordField(
                    controller: _confirmNewPasswordController,
                    obscureText: _obscureConfirmPassword,
                    onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                    hintColor: hintColor,
                    fillColor: fillColor,
                    borderColor: borderColor,
                    primaryColor: primaryColor,
                    iconColor: textColor,
                    validator: (v) {
                      if (v == null || v.isEmpty) return "Please confirm your new password";
                      if (v != _newPasswordController.text) return "Passwords do not match";
                      return null;
                    },
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      text,
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: color),
    ),
  );

  Widget _buildPasswordField({
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onPressed,
    required Color hintColor,
    required Color fillColor,
    required Color borderColor,
    required Color primaryColor,
    required Color iconColor,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      cursorColor: const Color(0xFFB8D435),
      style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
      validator: validator,
      decoration: InputDecoration(
        hintText: "Password",
        hintStyle: TextStyle(color: hintColor),
        suffixIcon: IconButton(
          icon: Icon(
            obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: Colors.grey,
          ),
          onPressed: onPressed,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        filled: true,
        fillColor: fillColor,
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: borderColor, width: 1),
          borderRadius: BorderRadius.circular(8),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: primaryColor, width: 1.5),
          borderRadius: BorderRadius.circular(8),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: borderColor, width: 1),
          borderRadius: BorderRadius.circular(8),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: BorderSide(color: primaryColor, width: 1.5),
          borderRadius: BorderRadius.circular(8),
        ),
        errorStyle: const TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.w500),
      ),
    );
  }

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmNewPasswordController.dispose();
    super.dispose();
  }
}