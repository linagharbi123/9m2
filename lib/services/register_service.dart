// lib/services/register_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_service.dart';

class RegisterService {
  static const String baseUrl = 'https://www.9m2.coffee/api';

  static Future<Map<String, dynamic>> registerUser({
    required String email,
    required String fullName,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/register-mobile');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'full_name': fullName,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      // Si la réponse contient un token (certaines API le renvoient directement)
      if (data.containsKey('token') && data.containsKey('refresh_token')) {
        await AuthService.saveTokens(data['token'], data['refresh_token']);
      }

      return {'success': true, 'message': data['message'] ?? 'Register successfully!'};
    } else {
      try {
        final data = jsonDecode(response.body);
        return {'success': false, 'message': data['message'] ?? 'Registration failed'};
      } catch (e) {
        return {'success': false, 'message': 'Registration failed'};
      }
    }
  }
}
