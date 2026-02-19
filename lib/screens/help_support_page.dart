import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

class HelpSupportPage extends StatefulWidget {
  const HelpSupportPage({Key? key}) : super(key: key);

  @override
  State<HelpSupportPage> createState() => _HelpSupportPageState();
}

class _HelpSupportPageState extends State<HelpSupportPage> {
  final _formKey = GlobalKey<FormState>();
  final Dio _dio = Dio();

  String name = '';
  String email = '';
  String phone = '';
  String message = '';

  bool _isLoading = false;

  final String apiUrl = "https://www.9m2.coffee/send-contact-admin";

  Future<void> _sendMessage() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      FormData formData = FormData.fromMap({
        "name": name.trim(),
        "email": email.trim(),
        "phone": phone.trim(),
        "message": message.trim(),
      });

      final response = await _dio.post(
        "https://www.9m2.coffee/send-contact-admin",
        data: formData,
        options: Options(
          headers: {
            "Content-Type": "multipart/form-data",
          },
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final json = response.data;
        if (json["success"] == true) {
          _showModernDialog(
            title: "Success",
            message: json["message"] ?? "Your message has been sent successfully.",
            icon: Icons.check_circle,
            color: const Color(0xFFB8D435),
            isSuccess: true,
          );

          _formKey.currentState!.reset();
          setState(() {
            name = email = phone = message = '';
          });
        }
      }
    } on DioException catch (e) {
      String errorMsg = "An error occurred. Please try again.";

      if (e.response?.data != null) {
        final data = e.response!.data;
        if (data is Map && data["message"] != null) {
          errorMsg = data["message"];
        }
      } else if (e.message?.contains("Connection reset by peer") == true) {
        errorMsg = "Connection issue. Please check your internet and try again.";
      }

      _showModernDialog(
        title: "Error",
        message: errorMsg,
        icon: Icons.error,
        color: Colors.orange,
        isSuccess: false,
      );
    } catch (e) {
      _showModernDialog(
        title: "Error",
        message: "Unexpected error. Please try again later.",
        icon: Icons.wifi_off,
        color: Colors.red,
        isSuccess: false,
      );
    } finally {
      setState(() => _isLoading = false);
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
                        if (isSuccess) {}
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        "OK",
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: -35,
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(color: color.withOpacity(0.2), shape: BoxShape.circle),
              ),
            ),
            Positioned(
              top: -30,
              child: Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))],
                ),
                child: Center(
                  child: Icon(icon, size: 32, color: color),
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
    final labelColor = isDark ? Colors.grey.shade300 : Colors.black;
    final fillColor = isDark ? Colors.grey.shade900 : const Color(0xFFF8F8F8);
    final primaryColor = theme.colorScheme.primary;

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
            "Help & Support",
            style: TextStyle(
              color: theme.appBarTheme.foregroundColor,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "We're here to help! Fill out the form and we’ll get back to you soon.",
                  style: TextStyle(fontSize: 14, color: textColor.withOpacity(0.87), height: 1.4),
                ),
                const SizedBox(height: 25),

                // Name
                _buildLabel("Name", labelColor),
                _buildTextField(
                  hintText: "Enter your name",
                  onChanged: (val) => name = val,
                  validator: (val) => val!.trim().isEmpty ? "Name is required" : null,
                ),

                const SizedBox(height: 15),
                _buildLabel("Email", labelColor),
                _buildTextField(
                  hintText: "Enter your email",
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (val) => email = val,
                  validator: (val) {
                    if (val!.trim().isEmpty) return "Email is required";
                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(val)) {
                      return "Enter a valid email";
                    }
                    return null;
                  },
                ),

                // ==================== PHONE FIELD MODIFIÉ ====================
                const SizedBox(height: 15),
                _buildLabel("Phone", labelColor),
                _buildTextField(
                  hintText: "Enter phone number",
                  keyboardType: TextInputType.phone, // Clavier numérique
                  onChanged: (val) => phone = val,
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return "Phone is required";
                    }
                    // Autorise le + au début, puis uniquement des chiffres
                    final phoneRegExp = RegExp(r'^\+?[0-9]+$');
                    if (!phoneRegExp.hasMatch(val.trim())) {
                      return "Please enter a valid phone number (digits only)";
                    }
                    return null;
                  },
                ),
                // ============================================================

                const SizedBox(height: 15),
                _buildLabel("Message", labelColor),
                _buildTextField(
                  hintText: "Enter your message",
                  maxLines: 5,
                  onChanged: (val) => message = val,
                  validator: (val) => val!.trim().isEmpty ? "Message is required" : null,
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    onPressed: _isLoading ? null : _sendMessage,
                    child: _isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                        : const Text(
                      "Send",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                  ),
                ),

                const SizedBox(height: 15),
                Center(
                  child: Text(
                    "We usually respond within 24 hours.",
                    style: TextStyle(fontSize: 13, color: hintColor, fontWeight: FontWeight.w400),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, Color color) {
    return Text(
      text,
      style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w500),
    );
  }

  Widget _buildTextField({
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    required ValueChanged<String> onChanged,
    String? Function(String?)? validator,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final hintColor = isDark ? Colors.grey.shade600 : Colors.grey;
    final fillColor = isDark ? Colors.grey.shade900 : const Color(0xFFF8F8F8);

    return TextFormField(
      validator: validator,
      onChanged: onChanged,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: TextStyle(fontSize: 14, color: textColor),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: hintColor, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        filled: true,
        fillColor: fillColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.red.shade400),
        ),
      ),
    );
  }
}