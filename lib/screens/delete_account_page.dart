import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../services/push_notification_service.dart';
import '../services/user_service.dart';
import 'register_screen.dart';

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  static const String _baseUrl = 'https://www.9m2.coffee/api';
  static const String _requestCodeEndpoint = '$_baseUrl/request-delete-account';
  static const String _verifyCodeEndpoint = '$_baseUrl/verify-deleted-token';
  static const String _deleteAccountEndpoint = '$_baseUrl/delete-account';

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();

  int _currentStep = 0;
  bool _isLoading = false;
  String? _verificationToken;

  @override
  void initState() {
    super.initState();
    _loadUserEmail();
  }

  Future<void> _loadUserEmail() async {
    final email = await UserService.getUserEmail();
    if (email != null && email.isNotEmpty && mounted) {
      _emailController.text = email;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _requestDeleteCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      _showMessage('Please enter a valid email address.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final token = await AuthService.getAccessToken();
      final request = http.MultipartRequest('POST', Uri.parse(_requestCodeEndpoint))
        ..fields['email'] = email;

      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final body = jsonDecode(response.body) as Map<String, dynamic>;
          final success = body['success'] == true;
          final message = _normalizeApiMessage(body['message']?.toString());

          if (success) {
            if (!mounted) return;
            setState(() => _currentStep = 1);
            _showMessage(
              message.isNotEmpty
                  ? message
                  : 'Account deletion verification code has been sent to your email.',
            );
          } else {
            _showMessage(
              message.isNotEmpty ? message : 'Unable to send verification code.',
              isError: true,
            );
          }
          return;
        } catch (_) {}

        if (!mounted) return;
        setState(() => _currentStep = 1);
        _showMessage('Account deletion verification code has been sent to your email.');
      } else {
        _showApiError(response, fallback: 'Unable to send verification code.');
      }
    } catch (e) {
      _showMessage('Network error. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyCode() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      _showMessage('Please enter the verification code.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final authToken = await AuthService.getAccessToken();
      final request = http.MultipartRequest('POST', Uri.parse(_verifyCodeEndpoint))
        ..fields['token'] = code;

      if (authToken != null && authToken.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $authToken';
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final body = jsonDecode(response.body) as Map<String, dynamic>;
          final success = body['success'] == true;
          final message = _normalizeApiMessage(body['message']?.toString());

          if (success) {
            if (!mounted) return;
            _verificationToken = code;
            setState(() => _currentStep = 2);
            _showMessage(
              message.isNotEmpty ? message : 'Verification token is valid.',
            );
          } else {
            _showMessage(
              message.isNotEmpty ? message : 'Invalid or expired verification code.',
              isError: true,
            );
          }
          return;
        } catch (_) {}

        if (!mounted) return;
        _verificationToken = code;
        setState(() => _currentStep = 2);
        _showMessage('Verification token is valid.');
      } else {
        _showApiError(response, fallback: 'Invalid or expired verification code.');
      }
    } catch (e) {
      _showMessage('Network error. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteAccount() async {
    final verificationToken = _verificationToken ?? _codeController.text.trim();
    if (verificationToken.isEmpty) {
      _showMessage('Verification token is missing. Please verify your code first.', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final authToken = await AuthService.getAccessToken();
      final request = http.MultipartRequest('POST', Uri.parse(_deleteAccountEndpoint))
        ..fields['token'] = verificationToken;

      if (authToken != null && authToken.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $authToken';
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        try {
          final body = jsonDecode(response.body) as Map<String, dynamic>;
          final success = body['success'] == true;
          final message = _normalizeApiMessage(body['message']?.toString());

          if (!success) {
            _showMessage(
              message.isNotEmpty ? message : 'Unable to delete account.',
              isError: true,
            );
            return;
          }

          if (message.isNotEmpty) {
            _showMessage(message);
          }
        } catch (_) {}

        await PushNotificationService.removeTokenFromBackend();
        await PushNotificationService.dispose();
        await AuthService.clearTokens();
        await UserService.clearUserData();

        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const RegisterScreen()),
          (route) => false,
        );
      } else {
        _showApiError(response, fallback: 'Unable to delete account.');
      }
    } catch (e) {
      _showMessage('Network error. Please try again.', isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showApiError(http.Response response, {required String fallback}) {
    try {
      final body = jsonDecode(response.body);
      if (body is Map<String, dynamic>) {
        final rawMsg = body['message']?.toString() ?? body['error']?.toString();
        final normalizedMsg = _normalizeApiMessage(rawMsg);
        _showMessage(
          normalizedMsg.isNotEmpty ? normalizedMsg : fallback,
          isError: true,
        );
        return;
      }
    } catch (_) {}
    _showMessage(fallback, isError: true);
  }

  String _normalizeApiMessage(String? message) {
    if (message == null || message.trim().isEmpty) return '';
    return message.replaceAll(RegExp('student', caseSensitive: false), 'user');
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final theme = Theme.of(context);
    final background = isError
        ? theme.colorScheme.error.withOpacity(0.95)
        : const Color(0xFFB8D435);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: background,
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyMedium?.color ?? Colors.black87;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'Delete Account',
          style: TextStyle(
            color: theme.appBarTheme.foregroundColor,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StepHeader(currentStep: _currentStep),
            const SizedBox(height: 24),
            if (_currentStep == 0) ...[
              Text('Step 1: Enter your email', style: TextStyle(color: textColor)),
              const SizedBox(height: 10),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'Your email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              _ActionButton(
                label: 'Send code',
                isLoading: _isLoading,
                onPressed: _requestDeleteCode,
              ),
            ],
            if (_currentStep == 1) ...[
              Text('Step 2: Enter verification code', style: TextStyle(color: textColor)),
              const SizedBox(height: 10),
              TextField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Code sent by email',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      label: 'Verify code',
                      isLoading: _isLoading,
                      onPressed: _verifyCode,
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: _isLoading ? null : _requestDeleteCode,
                    child: const Text('Resend'),
                  ),
                ],
              ),
            ],
            if (_currentStep == 2) ...[
              Text(
                'Step 3: Confirm account deletion',
                style: TextStyle(color: textColor),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.withOpacity(0.25)),
                ),
                child: const Text(
                  'This action is permanent. Your account data will be deleted.',
                ),
              ),
              const SizedBox(height: 16),
              _ActionButton(
                label: 'Delete my account',
                isLoading: _isLoading,
                onPressed: _deleteAccount,
                isDestructive: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  final int currentStep;
  const _StepHeader({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: List.generate(3, (index) {
        final isDone = index <= currentStep;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
            height: 8,
            decoration: BoxDecoration(
              color: isDone ? theme.colorScheme.primary : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;
  final bool isDestructive;

  const _ActionButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isDestructive ? Colors.red : theme.colorScheme.primary,
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : Text(label, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}
