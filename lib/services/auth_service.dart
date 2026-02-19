import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../global.dart' as globals;

class AuthService {
  static const String baseUrl = 'https://www.9m2.coffee/api';

  /// 🔑 Sauvegarde les tokens localement (SharedPreferences) et globalement
  static Future<void> saveTokens(String token, String refresh) async {
    globals.accessToken = token;
    globals.refreshToken = refresh;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('refresh_token', refresh);
    print('💾 Tokens sauvegardés');
  }

  /// 📦 Charge les tokens au démarrage de l'app
  static Future<void> loadTokens() async {
    final prefs = await SharedPreferences.getInstance();
    globals.accessToken = prefs.getString('token');
    globals.refreshToken = prefs.getString('refresh_token');
    print('📥 Tokens chargés : accessToken=${globals.accessToken != null ? globals.accessToken!.substring(0, 20) + "..." : "null"}');
  }

  /// 🔹 Récupérer le token d’accès
  static Future<String?> getAccessToken() async {
    if (globals.accessToken != null) return globals.accessToken;

    final prefs = await SharedPreferences.getInstance();
    globals.accessToken = prefs.getString('token');
    return globals.accessToken;
  }

  /// 🔹 Récupérer le refresh token
  static Future<String?> getRefreshToken() async {
    if (globals.refreshToken != null) return globals.refreshToken;

    final prefs = await SharedPreferences.getInstance();
    globals.refreshToken = prefs.getString('refresh_token');
    return globals.refreshToken;
  }

  /// 🔁 Rafraîchir le token d’accès avec le refresh token
  static Future<bool> refreshToken() async {
    final refresh = await getRefreshToken();
    if (refresh == null) {
      print('⚠️ Aucun refresh token disponible');
      return false;
    }

    try {
      final url = Uri.parse('$baseUrl/token/refresh');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh_token': refresh}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await saveTokens(data['token'], data['refresh_token']);
        print('✅ Nouveau token rafraîchi');
        return true;
      } else {
        print('⚠️ Erreur de refresh token : ${response.statusCode}');
        return false;
      }
    } catch (e) {
      print('🔥 Exception lors du refresh token : $e');
      return false;
    }
  }

  /// ♻️ Met à jour uniquement le token d'accès (ex: après update profile)
  static Future<void> updateAccessToken(String token) async {
    globals.accessToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    print('🔄 Token mis à jour');
  }

  /// 🚪 Supprime les tokens (logout)
  static Future<void> clearTokens() async {
    globals.accessToken = null;
    globals.refreshToken = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('refresh_token');
    print('🗑️ Tokens supprimés');
  }
}
