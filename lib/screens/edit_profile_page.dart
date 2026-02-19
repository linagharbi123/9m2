import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme_provider.dart';
import 'profile_page.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'register_screen.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({Key? key}) : super(key: key);

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final FocusScopeNode _focusScopeNode = FocusScopeNode();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  String? _token;

  @override
  void initState() {
    super.initState();
    _checkTokenAndLoadData();
  }

  Future<void> _checkTokenAndLoadData() async {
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
    await _loadUserProfileFromApi();
  }

  Future<void> _loadUserProfileFromApi() async {
    try {
      final response = await http.get(
        Uri.parse('https://www.9m2.coffee/api/show-profile'),
        headers: {'Authorization': 'Bearer $_token'},
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final userData = jsonResponse['data'][0] as Map<String, dynamic>;

        final String fullName = userData['full_name']?.toString().trim() ?? '';
        final String email = userData['email']?.toString().trim() ?? '';
        final String phoneNumber = userData['phone_number']?.toString().trim() ?? '';
        final String address = userData['address']?.toString().trim() ?? '';

        _nameController.text = fullName;
        _emailController.text = email;
        _phoneController.text = phoneNumber;
        _addressController.text = address;

        if (fullName.isNotEmpty) await UserService.saveUserFullName(fullName);
        if (email.isNotEmpty) await UserService.saveUserEmail(email);
      }
    } catch (e) {
      debugPrint("Erreur chargement profil: $e");
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    var request = http.MultipartRequest(
      'POST',
      Uri.parse('https://www.9m2.coffee/api/update-profile'),
    );

    request.headers['Authorization'] = 'Bearer $_token';

    request.fields['fullName'] = _nameController.text.trim();
    request.fields['phone'] = _phoneController.text.trim();
    request.fields['address'] = _addressController.text.trim();
    request.fields['username'] = _emailController.text.trim();
    request.fields['email'] = _emailController.text.trim();

    try {
      final response = await request.send();
      final respStr = await response.stream.bytesToString();

      if (!mounted) return;

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = json.decode(respStr);
        final dynamic dataPayload = jsonResponse['data'];
        final Map<String, dynamic>? objectPayload = dataPayload is Map<String, dynamic>
            ? dataPayload
            : dataPayload is List && dataPayload.isNotEmpty
            ? (dataPayload.first as Map<String, dynamic>?)
            : null;

        final profilePayload = objectPayload ?? jsonResponse;

        final newName = (profilePayload['full_name'] ??
            jsonResponse['full_name'] ??
            _nameController.text)
            .toString()
            .trim();
        final newEmail = (profilePayload['email'] ??
            jsonResponse['email'] ??
            _emailController.text)
            .toString()
            .trim();
        final newToken = (profilePayload['token'] ?? jsonResponse['token'])?.toString();

        await UserService.saveUserFullName(newName);
        await UserService.saveUserEmail(newEmail);

        if (newToken != null && newToken.isNotEmpty) {
          await AuthService.updateAccessToken(newToken);
          setState(() => _token = newToken);
        }

        // Popup succès identique à EditPasswordPage
        _showModernDialog(
          title: "Success",
          message: jsonResponse['message'] ?? "Profile updated successfully!",
          icon: Icons.check_circle,
          color: const Color(0xFFB8D435),
          isSuccess: true,
        );
      } else {
        // Popup erreur
        final errorMsg = json.decode(respStr)['message'] ?? 'Failed to update profile';
        _showModernDialog(
          title: "Error",
          message: errorMsg,
          icon: Icons.error,
          color: Colors.orange,
          isSuccess: false,
        );
      }
    } catch (e) {
      // Popup erreur réseau
      _showModernDialog(
        title: "Network Error",
        message: "Please check your internet connection.",
        icon: Icons.wifi_off,
        color: Colors.red,
        isSuccess: false,
      );
    }
  }

  // ←←←← POPUP IDENTIQUE À CELUI DE EditPasswordPage →→→→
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
                        Navigator.of(context).pop(); // ferme le dialog
                        if (isSuccess) {
                          Navigator.of(context).pop(); // ferme la page EditProfile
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

            // Cercle blanc + icône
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
            "Edit Profile",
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
                onPressed: _saveChanges,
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
                  _buildLabel("User name", textColor),
                  _buildTextField(
                    controller: _nameController,
                    hint: "name",
                    hintColor: hintColor,
                    fillColor: fillColor,
                    borderColor: borderColor,
                    primaryColor: primaryColor,
                    validator: (v) => v == null || v.isEmpty ? "Please enter your name" : null,
                  ),
                  const SizedBox(height: 15),

                  _buildLabel("Email", textColor),
                  _buildTextField(
                    controller: _emailController,
                    hint: "jhon.doe@gmail.com",
                    keyboardType: TextInputType.emailAddress,
                    hintColor: hintColor,
                    fillColor: fillColor,
                    borderColor: borderColor,
                    primaryColor: primaryColor,
                    validator: (v) {
                      if (v == null || v.isEmpty) return "Please enter your email";
                      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) {
                        return "Invalid email format";
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),

                  _buildLabel("Phone", textColor),
                  _buildTextField(
                    controller: _phoneController,
                    hint: "50 800 700",
                    keyboardType: TextInputType.phone,
                    hintColor: hintColor,
                    fillColor: fillColor,
                    borderColor: borderColor,
                    primaryColor: primaryColor,
                    validator: (v) {
                      if (v == null || v.isEmpty) return "Please enter your phone number";
                      if (!RegExp(r'^[0-9]{8,16}$').hasMatch(v)) return "Phone must be 8–16 digits";
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),

                  _buildLabel("Address", textColor),
                  _buildTextField(
                    controller: _addressController,
                    hint: "Enter your address",
                    hintColor: hintColor,
                    fillColor: fillColor,
                    borderColor: borderColor,
                    primaryColor: primaryColor,
                    validator: (v) => null,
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    required Color hintColor,
    required Color fillColor,
    required Color borderColor,
    required Color primaryColor,
    bool enabled = true,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      cursorColor: const Color(0xFFB8D435),
      enabled: enabled,
      style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: hintColor),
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
        disabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: borderColor.withOpacity(0.5), width: 1),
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
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _focusScopeNode.dispose();
    super.dispose();
  }
}