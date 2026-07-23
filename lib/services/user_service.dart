// lib/services/user_service.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'dart:io'; // Added for Directory and File

class UserService {
  static const String _profileImageKey = 'remoteProfileImage';
  static const String _localProfileImageKey = 'localProfileImage';
  static const String _userNameKey = 'userName';
  static const String _userEmailKey = 'userEmail';
  static const String _userFullNameKey = 'userFullName'; // Nouvelle clé pour full_name

  /// 📸 Sauvegarde l'URL de l'image de profil
  static Future<void> saveProfileImageUrl(String imageUrl) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileImageKey, imageUrl);
    print('Image de profil sauvegardée : $imageUrl');
  }

  /// 📸 Sauvegarde le chemin local de l'image de profil
  static Future<void> saveLocalProfileImage(String imagePath) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localProfileImageKey, imagePath);
    print('Image locale de profil sauvegardée : $imagePath');
  }

  /// 📸 Supprime l'image locale de profil du cache
  static Future<void> removeLocalProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_localProfileImageKey);
    print('Image locale de profil supprimée du cache');
  }

  /// 📸 Récupère l'URL de l'image de profil
  static Future<String?> getProfileImageUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_profileImageKey);
  }

  /// 📸 Récupère le chemin local de l'image de profil
  static Future<String?> getLocalProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_localProfileImageKey);
  }

  /// 📸 Supprime l'URL distante invalide (ex: 404) pour éviter de retenter
  static Future<void> clearInvalidProfileImageUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileImageKey);
    print('URL image de profil invalide supprimée du cache');
  }

  /// 👤 Sauvegarde le nom de l'utilisateur
  static Future<void> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, name);
    print('Nom utilisateur sauvegardé : $name');
  }

  /// 👤 Récupère le nom de l'utilisateur
  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  /// 📧 Sauvegarde l'email de l'utilisateur
  static Future<void> saveUserEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userEmailKey, email);
    print('Email utilisateur sauvegardé : $email');
  }

  /// 📧 Récupère l'email de l'utilisateur
  static Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey);
  }

  /// 👤 Sauvegarde le full_name de l'utilisateur (depuis /api/show-profile)
  static Future<void> saveUserFullName(String fullName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userFullNameKey, fullName);
    print('Full name sauvegardé : $fullName');
  }

  /// 👤 Récupère le full_name de l'utilisateur
  static Future<String?> getUserFullName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userFullNameKey);
  }

  /// 🔄 Charge l'image de profil depuis l'API
  static Future<String?> loadProfileImageFromAPI() async {
    final uri = Uri.parse('https://www.9m2.coffee/api/show-profile-image');
    final response = await _authorizedGet(uri);
    if (response == null) {
      print('Impossible de charger l\'image de profil (token manquant)');
      return null;
    }

    print("Statut image profil: ${response.statusCode}");

    if (response.statusCode == 200) {
      final contentType = response.headers['content-type'] ?? '';

      if (contentType.contains('application/json')) {
        final data = json.decode(response.body);
        if (data['imgLink'] != null && data['imgLink'].toString().isNotEmpty) {
          final url = 'https://www.9m2.coffee/uploads/${data['imgLink']}';
          await saveProfileImageUrl(url);
          return url;
        }
      } else if (contentType.contains('image')) {
        // Réponse image directe: enregistrer en local et retourner le chemin
        try {
          final tempDir = Directory.systemTemp;
          final extension = contentType.contains('png') ? 'png' : contentType.contains('jpeg') || contentType.contains('jpg') ? 'jpg' : 'img';
          final file = File('${tempDir.path}/profile_image.$extension');
          await file.writeAsBytes(response.bodyBytes, flush: true);
          await saveLocalProfileImage(file.path);
          return file.path;
        } catch (e) {
          print('Erreur sauvegarde image directe: $e');
        }
      }
    } else {
      print("Erreur récupération image: ${response.statusCode}");
    }

    return null;
  }

  static Future<http.Response?> _authorizedGet(Uri uri) async {
    var token = await AuthService.getAccessToken();
    if (token == null) return null;

    Map<String, String> headers = {'Authorization': 'Bearer $token'};
    http.Response response = await http.get(uri, headers: headers);

    if (response.statusCode == 401) {
      print('Token expiré lors du chargement de l’image, tentative de refresh...');
      final refreshed = await AuthService.refreshToken();
      if (refreshed) {
        token = await AuthService.getAccessToken();
        if (token == null) return null;
        headers['Authorization'] = 'Bearer $token';
        response = await http.get(uri, headers: headers);
      } else {
        print('Refresh token impossible, nettoyage des données utilisateur');
        await AuthService.clearTokens();
        await clearUserData();
      }
    }

    return response;
  }

  /// 🔍 Vérifie si l'utilisateur a une image de profil (locale ou distante)
  static Future<bool> hasProfileImage() async {
    final localImage = await getLocalProfileImage();
    final remoteImage = await getProfileImageUrl();
    return (localImage != null && localImage.isNotEmpty) ||
        (remoteImage != null && remoteImage.isNotEmpty);
  }

  /// 🗑️ Supprime toutes les informations utilisateur (logout)
  static Future<void> clearUserData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileImageKey);
    await prefs.remove(_localProfileImageKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_userFullNameKey); // Supprime aussi le full_name
    print('Données utilisateur supprimées');
  }

  /// 🔄 Récupère l'image de profil (priorité: locale > distante > null)
  static Future<String?> getProfileImage() async {
    final localImage = await getLocalProfileImage();
    if (localImage != null && localImage.isNotEmpty) {
      return localImage;
    }

    final remoteImage = await getProfileImageUrl();
    if (remoteImage != null && remoteImage.isNotEmpty) {
      return remoteImage;
    }

    return null;
  }
}