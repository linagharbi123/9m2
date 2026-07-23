import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/auth_service.dart';
import '../services/push_notification_service.dart';
import '../services/user_service.dart';
import '../theme_provider.dart';
import 'order_history_page.dart';
import 'edit_profile_page.dart';
import 'settings_page.dart';
import 'register_screen.dart';
import 'edit_password_page.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({Key? key}) : super(key: key);
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool notificationsEnabled = true;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  String? _token;
  String? _profileImage;
  File? _localImage;
  final ImagePicker _picker = ImagePicker();
  bool _imageJustUploaded = false; // Flag pour indiquer qu'une image vient d'être uploadée

  // Nom affiché immédiatement
  String _fullName = 'Utilisateur'; // fallback

  @override
  void initState() {
    super.initState();
    _loadLocalImage();
    _loadCachedNameAndCheckAuth(); // Charge nom + token
  }

  /// Charge le nom en cache + vérifie le token
  Future<void> _loadCachedNameAndCheckAuth() async {
    // 1. Nom depuis le cache
    final cachedName = await UserService.getUserFullName();
    if (cachedName != null && cachedName.isNotEmpty) {
      setState(() => _fullName = cachedName);
    }

    // 2. Vérifie le token
    final token = await AuthService.getAccessToken();
    if (!mounted) return;
    if (token == null) {
      print("Aucun token trouvé, redirection vers RegisterScreen");
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const RegisterScreen()),
            (route) => false,
      );
      return;
    }
    print("Token récupéré : ${token.substring(0, 40)}...");
    setState(() => _token = token);

    // 3. Rafraîchir les données en arrière-plan
    _fetchUserProfile(); // Met à jour le nom si besoin
    _fetchProfileImageIfNeeded();
  }

  /// Charge l'image locale ou distante
  Future<void> _loadLocalImage() async {
    final localImagePath = await UserService.getLocalProfileImage();
    final remoteImageUrl = await UserService.getProfileImageUrl();
    
    // Charger l'image locale si elle existe
    if (localImagePath != null && File(localImagePath).existsSync()) {
      final localFile = File(localImagePath);
      final stat = await localFile.stat();
      final now = DateTime.now();
      final fileAge = now.difference(stat.modified);
      
      // Si l'image locale a été modifiée récemment (moins de 5 minutes), considérer qu'elle vient d'être uploadée
      if (fileAge.inMinutes < 5) {
        _imageJustUploaded = true;
        print("Image locale récente détectée (modifiée il y a ${fileAge.inMinutes} minutes), skip du fetch serveur");
      }
      
      if (!mounted) return;
      setState(() {
        _localImage = localFile;
      });
    }
    
    // Charger l'URL distante (sera utilisée comme fallback si locale n'existe pas)
    if (remoteImageUrl != null && remoteImageUrl.isNotEmpty) {
      if (!mounted) return;
      setState(() {
        _profileImage = remoteImageUrl;
      });
    }
  }

  /// Récupère le profil (nom) en arrière-plan
  Future<void> _fetchUserProfile() async {
    try {
      final response = await _authorizedGet('show-profile');
      if (response == null) return;

      print("Statut show-profile: ${response.statusCode}");
      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        final userData = jsonResponse['data'][0] as Map<String, dynamic>;

        final String? fullName = userData['full_name']?.toString().trim();
        final String displayName = fullName?.isNotEmpty == true
            ? fullName!
            : (userData['email']?.toString().split('@').first ?? 'Utilisateur');

        if (mounted) {
          setState(() => _fullName = displayName);
        }
        await UserService.saveUserFullName(displayName);
      }
    } catch (e) {
      // Silently fail for background operations - user already has cached name
      print("Erreur lors de la récupération du profil: $e");
    }
  }

  /// Charge l'image seulement si pas en cache
  Future<void> _fetchProfileImageIfNeeded() async {
    // Ne pas récupérer l'image depuis le serveur si une image vient d'être uploadée
    if (_imageJustUploaded) {
      print("Image récemment uploadée, skip du fetch depuis le serveur");
      return;
    }
    
    final hasImage = await UserService.hasProfileImage();
    if (!hasImage) {
      await _fetchProfileImage();
    }
  }

  /// Récupère l'image du profil
  Future<void> _fetchProfileImage() async {
    // Ne pas récupérer l'image depuis le serveur si une image vient d'être uploadée
    if (_imageJustUploaded) {
      print("Image récemment uploadée, skip du fetch depuis le serveur");
      return;
    }
    
    // Vérifier si on a déjà une image locale récente avant de la remplacer
    final localImagePath = await UserService.getLocalProfileImage();
    if (localImagePath != null && File(localImagePath).existsSync()) {
      try {
        final localFile = File(localImagePath);
        final stat = await localFile.stat();
        final now = DateTime.now();
        final fileAge = now.difference(stat.modified);
        
        // Si l'image locale a été modifiée récemment (moins de 5 minutes), ne pas la remplacer
        if (fileAge.inMinutes < 5) {
          print("Image locale récente détectée (modifiée il y a ${fileAge.inMinutes} minutes), skip du fetch serveur");
          return;
        }
      } catch (e) {
        print("Erreur vérification date image locale: $e");
      }
    }
    
    try {
      final response = await _authorizedGet('show-profile-image');
      if (response == null) return;

      print("Statut image profil: ${response.statusCode}");
      if (response.statusCode == 200) {
        final contentType = response.headers['content-type'] ?? '';
        if (contentType.contains('application/json')) {
          final data = json.decode(response.body);
          if (data['imgLink'] != null && data['imgLink'].toString().isNotEmpty) {
            final url = 'https://www.9m2.coffee/uploads/${data['imgLink']}';
            // Ne mettre à jour que si on n'a pas d'image locale récente
            if (!_imageJustUploaded) {
              if (!mounted) return;
              setState(() => _profileImage = url);
              await UserService.saveProfileImageUrl(url);
            }
          }
        } else if (contentType.contains('image')) {
          // Ne pas écraser l'image locale si une image vient d'être uploadée
          if (!_imageJustUploaded) {
            final tempDir = Directory.systemTemp;
            final file = File('${tempDir.path}/profile_image_${DateTime.now().millisecondsSinceEpoch}.jpg');
            await file.writeAsBytes(response.bodyBytes);
            if (!mounted) return;
            setState(() => _localImage = file);
            await UserService.saveLocalProfileImage(file.path);
          }
        }
      }
    } catch (e) {
      // Silently fail for background operations - user already has cached image
      print("Erreur lors de la récupération de l'image: $e");
    }
  }

  Future<void> _logout() async {
    try {
      print("Déconnexion en cours...");
      await _googleSignIn.signOut();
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
    } catch (e) {
      print('Erreur lors de la déconnexion : $e');
      if (!mounted) return;
    }
  }

  Future<void> _handleNotificationToggle(bool enabled) async {
    setState(() => notificationsEnabled = enabled);
    try {
      await PushNotificationService.updatePushPreference(enabled);
      if (enabled) {
        await PushNotificationService.registerDevice();
      } else {
        await PushNotificationService.removeTokenFromBackend();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => notificationsEnabled = !enabled);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update notification preference.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// Sauvegarde l'image après un upload réussi (en arrière-plan)
  Future<void> _saveImageAfterUpload(File imageFile, String imageUrl) async {
    try {
      // Supprimer l'ancienne image locale du cache
      final oldLocalPath = await UserService.getLocalProfileImage();
      if (oldLocalPath != null) {
        try {
          final oldFile = File(oldLocalPath);
          if (oldFile.existsSync()) {
            await oldFile.delete();
          }
        } catch (e) {
          print("Erreur suppression ancienne image locale: $e");
        }
      }
      
      // Copier l'image dans un emplacement permanent pour la garder en cache
      try {
        final appDir = Directory.systemTemp;
        final permanentImagePath = '${appDir.path}/profile_image_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final permanentImageFile = await imageFile.copy(permanentImagePath);
        
        // Marquer qu'une image vient d'être uploadée pour empêcher le fetch depuis le serveur
        _imageJustUploaded = true;
        
        // Mettre à jour avec l'URL distante ET garder l'image locale comme fallback
        if (!mounted) return;
        setState(() {
          _profileImage = imageUrl;
          _localImage = permanentImageFile; // Garder l'image locale comme fallback
        });
        
        // Sauvegarder l'URL distante ET le chemin local pour le fallback
        await UserService.saveProfileImageUrl(imageUrl);
        await UserService.saveLocalProfileImage(permanentImageFile.path);
      } catch (e) {
        print("Erreur lors de la copie de l'image: $e");
        // Marquer qu'une image vient d'être uploadée
        _imageJustUploaded = true;
        // Si la copie échoue, garder quand même l'image originale
        if (!mounted) return;
        setState(() {
          _profileImage = imageUrl;
          _localImage = imageFile;
        });
        await UserService.saveProfileImageUrl(imageUrl);
        await UserService.saveLocalProfileImage(imageFile.path);
      }
    } catch (e) {
      print("Erreur lors de la sauvegarde de l'image: $e");
    }
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final token = await AuthService.getAccessToken();
      if (token == null) {
        print("Impossible de téléverser l'image: token manquant");
        return;
      }
      final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
      if (pickedFile == null) return;
      File imageFile = File(pickedFile.path);
      if (!mounted) return;
      
      // Afficher immédiatement l'image sélectionnée
      setState(() {
        _localImage = imageFile;
        _profileImage = null; // Réinitialiser l'URL distante pour forcer l'affichage local
      });
      
      try {
        var request = http.MultipartRequest(
          'POST',
          Uri.parse('https://www.9m2.coffee/api/update-profile-image'),
        );
        request.files.add(await http.MultipartFile.fromPath(
          'url_image',
          imageFile.path,
          filename: path.basename(imageFile.path),
        ));
        request.headers['Authorization'] = 'Bearer $token';
        var response = await request.send();
        if (response.statusCode == 200) {
          var respStr = await response.stream.bytesToString();
          final imgLink = respStr.contains('imgLink')
              ? respStr.split('"imgLink":"')[1].split('"')[0]
              : null;
          if (imgLink != null) {
            final imageUrl = 'https://www.9m2.coffee/uploads/$imgLink';
            if (!mounted) return;
            
            // Afficher le message de succès immédiatement après la confirmation de l'upload
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Image updated successfully.'),
                backgroundColor: Color(0xFFB8D435),
              ),
            );
            
            // Continuer les opérations de sauvegarde en arrière-plan
            _saveImageAfterUpload(imageFile, imageUrl);
          }
        } else {
          // En cas d'échec, restaurer l'état précédent
          if (!mounted) return;
          setState(() {
            _localImage = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update image.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } on SocketException catch (e) {
        print("Erreur réseau lors de l'upload: $e");
        if (!mounted) return;
        setState(() {
          _localImage = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Network error. Please check your connection and try again.'),
            backgroundColor: Colors.red,
          ),
        );
      } on http.ClientException catch (e) {
        print("Erreur client lors de l'upload: $e");
        if (!mounted) return;
        setState(() {
          _localImage = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Network error. Please check your connection and try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print("Erreur picking/upload image: $e");
      if (!mounted) return;
      setState(() {
        _localImage = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('An error occurred. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<http.Response?> _authorizedGet(String endpoint) async {
    try {
      var token = await AuthService.getAccessToken();
      if (token == null) return null;

      final uri = Uri.parse('https://www.9m2.coffee/api/$endpoint');
      Map<String, String> headers = {'Authorization': 'Bearer $token'};
      http.Response response = await http.get(uri, headers: headers).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Request timeout');
        },
      );

      if (response.statusCode == 401) {
        print('Token expiré sur $endpoint, tentative de refresh...');
        final refreshed = await AuthService.refreshToken();
        if (refreshed) {
          token = await AuthService.getAccessToken();
          if (token == null) return null;
          headers['Authorization'] = 'Bearer $token';
          response = await http.get(uri, headers: headers).timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw TimeoutException('Request timeout');
            },
          );
        } else {
          print('Refresh impossible, redirection vers RegisterScreen');
          await AuthService.clearTokens();
          await UserService.clearUserData();
          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  (route) => false,
            );
          }
          return null;
        }
      }

      return response;
    } on http.ClientException catch (e) {
      print("Erreur client sur $endpoint: $e");
      return null;
    } on SocketException catch (e) {
      print("Erreur réseau sur $endpoint: $e");
      return null;
    } on TimeoutException catch (e) {
      print("Timeout sur $endpoint: $e");
      return null;
    } catch (e) {
      print("Erreur inattendue sur $endpoint: $e");
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black87);
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey;
    final borderColor = isDark ? Colors.grey.shade700 : Colors.grey.shade300;
    final cardColor = theme.cardColor;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Image.asset('assets/Vector.png', height: 20, width: 20, color: theme.appBarTheme.foregroundColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Profile',
            style: TextStyle(
              color: theme.appBarTheme.foregroundColor,
              fontWeight: FontWeight.w600,
              fontSize: 18,
            )),
        centerTitle: true,
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 100, vertical: 10),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF22626),
              minimumSize: const Size(double.infinity, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            onPressed: _logout,
            child: const Text(
              'Log Out',
              style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 10),
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                _buildProfileAvatar(),
                GestureDetector(
                  onTap: _pickAndUploadImage,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset('assets/edit.png', width: 18, height: 18, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Nom affiché immédiatement (comme l'image)
            Text(
              _fullName,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: textColor),
            ),
            const SizedBox(height: 25),
            _buildMenuItem(
              context: context,
              iconAsset: 'assets/edit1.png',
              title: 'Edit Profile',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const EditProfilePage())),
              subtitleColor: subtitleColor,
            ),
            _buildMenuItem(
              context: context,
              iconAsset: 'assets/edit1.png',
              title: 'Edit Password',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const EditPasswordPage())),
              subtitleColor: subtitleColor,
            ),
            _buildMenuItem(
              context: context,
              iconAsset: 'assets/time.png',
              title: 'Order History',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderHistoryPage())),
              subtitleColor: subtitleColor,
            ),
            _buildMenuItem(
              context: context,
              iconAsset: 'assets/setting.png',
              title: 'Settings',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsPage())),
              subtitleColor: subtitleColor,
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(color: borderColor),
                borderRadius: BorderRadius.circular(10),
                color: cardColor,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Image.asset('assets/notification.png', width: 20, height: 20, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Notification',
                              style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: textColor)),
                          const SizedBox(height: 4),
                          Text(
                            "If you turn off notification you won’t receive that your order is ready",
                            style: TextStyle(fontSize: 12, color: subtitleColor),
                          ),
                        ],
                      ),
                    ),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: notificationsEnabled,
                        onChanged: _handleNotificationToggle,
                        activeColor: Colors.white,
                        activeTrackColor: theme.colorScheme.primary,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: borderColor,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileAvatar() {
    // Priorité 1: Image locale (si disponible)
    if (_localImage != null && _localImage!.existsSync()) {
      return CircleAvatar(
        radius: 50,
        backgroundImage: FileImage(_localImage!),
      );
    }
    
    // Priorité 2: Image réseau avec fallback sur locale
    if (_profileImage != null && _profileImage!.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          _profileImage!,
          width: 100,
          height: 100,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            UserService.clearInvalidProfileImageUrl();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) setState(() => _profileImage = null);
            });
            final localPath = _localImage?.path;
            if (localPath != null && File(localPath).existsSync()) {
              return Image.file(
                File(localPath),
                width: 100,
                height: 100,
                fit: BoxFit.cover,
              );
            }
            return Image.asset(
              'assets/profile_girl.jpg',
              width: 100,
              height: 100,
              fit: BoxFit.cover,
            );
          },
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            // Pendant le chargement, utiliser l'image locale si disponible
            final localPath = _localImage?.path;
            if (localPath != null && File(localPath).existsSync()) {
              return Image.file(
                File(localPath),
                width: 100,
                height: 100,
                fit: BoxFit.cover,
              );
            }
            return const Center(
              child: CircularProgressIndicator(),
            );
          },
        ),
      );
    }
    
    // Priorité 3: Image par défaut
    return CircleAvatar(
      radius: 50,
      backgroundImage: const AssetImage('assets/profile_girl.jpg'),
    );
  }

  Widget _buildMenuItem({
    required BuildContext context,
    String? iconAsset,
    IconData? icon,
    required String title,
    required VoidCallback onTap,
    required Color subtitleColor,
  }) {
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyLarge?.color ?? Colors.black;
    final borderColor =
    theme.brightness == Brightness.dark ? Colors.grey.shade700 : Colors.grey.shade300;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      decoration: BoxDecoration(border: Border.all(color: borderColor), borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: theme.colorScheme.primary, borderRadius: BorderRadius.circular(10)),
          child: iconAsset != null
              ? Image.asset(iconAsset, width: 20, height: 20, color: Colors.white)
              : Icon(icon, color: Colors.white),
        ),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.w400, color: textColor)),
        trailing: Icon(Icons.arrow_forward_ios, size: 16, color: subtitleColor),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
      ),
    );
  }
}