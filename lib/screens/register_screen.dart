import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'dart:io';
import '../services/auth_service.dart';
import '../theme_provider.dart';
import 'login_screen.dart';
import 'home_screen.dart';
import 'package:crypto/crypto.dart';
import 'dart:math';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  bool _isGoogleLoading = false;
  bool _isAppleLoading = false;
  // Configuration Google Sign-In avec gestion d'erreur
  late final GoogleSignIn _googleSignIn;
  
  // ⚠️ IMPORTANT: Pour iOS, vous devez utiliser un Client ID Web dans Google Cloud Console
  // Format attendu: 'xxxxx.apps.googleusercontent.com'
  // Client ID Web: 641148541518-6d3nk8rgsctrblf9o623ilu1l2tr7n3a.apps.googleusercontent.com
  static const String? _googleServerClientId = '641148541518-6d3nk8rgsctrblf9o623ilu1l2tr7n3a.apps.googleusercontent.com';
  
  @override
  @override
  void initState() {
    super.initState();
    print('🔵 [DEBUG] RegisterScreen initialisée');
    print('🔵 [DEBUG] Initialisation de GoogleSignIn...');
    try {
      // Configuration pour iOS : serverClientId est requis pour éviter l'erreur redirect_uri
      final googleSignInConfig = <String, dynamic>{
        'scopes': ['email', 'profile'],
      };
      
      // Ajouter serverClientId si configuré (requis pour iOS)
      if (_googleServerClientId != null && _googleServerClientId!.isNotEmpty) {
        googleSignInConfig['serverClientId'] = _googleServerClientId;
        print('🔵 [DEBUG] serverClientId configuré: ${_googleServerClientId!.substring(0, _googleServerClientId!.length > 20 ? 20 : _googleServerClientId!.length)}...');
      } else {
        print('⚠️ [DEBUG] serverClientId non configuré - cela peut causer l\'erreur "Missing required parameter: redirect_uri" sur iOS');
        print('💡 [DEBUG] Pour résoudre: créez un Client ID Web dans Google Cloud Console et configurez _googleServerClientId');
      }
      
      _googleSignIn = GoogleSignIn(
        scopes: ['email', 'profile'],
        serverClientId: _googleServerClientId,
      );
      print('✅ [DEBUG] GoogleSignIn initialisé avec succès');
    } catch (e, stackTrace) {
      print('❌ [DEBUG] Erreur lors de l\'initialisation de GoogleSignIn: $e');
      print('❌ [DEBUG] Stack trace: $stackTrace');
      // Initialiser avec une configuration par défaut même en cas d'erreur
      _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    print('🔵 [DEBUG] _handleGoogleSignIn appelé');
    
    if (_isGoogleLoading) {
      print('⚠️ [DEBUG] Google Sign-In déjà en cours...');
      return;
    }

    print('🔵 [DEBUG] Mise à jour de l\'état _isGoogleLoading = true');
    setState(() => _isGoogleLoading = true);
    print('✅ [DEBUG] État mis à jour avec succès');
    
    print('🔵 [DEBUG] Début de la connexion Google...');
    print('🔵 [DEBUG] Initialisation du stopwatch...');
    final stopwatch = Stopwatch()..start();
    print('✅ [DEBUG] Stopwatch démarré');

    try {
      print('🔵 [DEBUG] Étape 1/7: Tentative de connexion Google...');
      
      // Vérifications préalables
      print('🔵 [DEBUG] Vérification de la disponibilité de Google Sign-In...');
      try {
        // Vérifier si l'utilisateur est déjà connecté
        final currentUser = await _googleSignIn.signInSilently();
        if (currentUser != null) {
          print('⚠️ [DEBUG] Utilisateur déjà connecté, déconnexion...');
          await _googleSignIn.signOut();
          print('✅ [DEBUG] Déconnexion effectuée');
        }
      } catch (e) {
        print('🔵 [DEBUG] Aucun utilisateur connecté (normal): $e');
      }
      
      print('🔵 [DEBUG] Appel de _googleSignIn.signIn()...');
      print('🔵 [DEBUG] Plateforme: ${Platform.operatingSystem}');
      print('🔵 [DEBUG] Scopes configurés: ${_googleSignIn.scopes}');
      
      // Vérifications préalables pour iOS
      if (Platform.isIOS) {
        print('🔵 [DEBUG] Vérifications iOS...');
        print('🔵 [DEBUG] - serverClientId configuré: ${_googleServerClientId != null}');
        if (_googleServerClientId != null) {
          print('🔵 [DEBUG] - serverClientId valeur: ${_googleServerClientId!.substring(0, _googleServerClientId!.length > 30 ? 30 : _googleServerClientId!.length)}...');
        }
        print('🔵 [DEBUG] - GoogleSignIn instance créée: ${_googleSignIn != null}');
      }
      
      // Petit délai pour s'assurer que l'UI est prête
      print('🔵 [DEBUG] Attente de 100ms avant signIn()...');
      await Future.delayed(const Duration(milliseconds: 100));
      print('✅ [DEBUG] Délai terminé, appel de signIn() maintenant...');
      
      GoogleSignInAccount? googleUser;
      
      // Utiliser un Zone pour capturer les erreurs non capturées
      try {
        await runZonedGuarded(() async {
          print('🔵 [DEBUG] Entrée dans runZonedGuarded...');
          try {
            print('🔵 [DEBUG] Appel effectif de _googleSignIn.signIn()...');
            print('🔵 [DEBUG] ⚠️ L\'interface de connexion Google devrait s\'afficher maintenant...');
            print('🔵 [DEBUG] Si vous ne voyez pas l\'interface, vérifiez qu\'elle n\'est pas cachée derrière l\'app');
            
            if (Platform.isIOS) {
              print('🔵 [DEBUG] [iOS] Vérifications avant signIn():');
              print('🔵 [DEBUG] [iOS] - Vérifiez que GoogleService-Info.plist est dans le projet Xcode');
              print('🔵 [DEBUG] [iOS] - Vérifiez que l\'URL scheme est configuré dans Info.plist');
              print('🔵 [DEBUG] [iOS] - Vérifiez les logs Xcode pour des erreurs natives');
            }
            
            // Augmenter le timeout à 60 secondes pour laisser le temps à l'utilisateur
            // L'interface de connexion peut prendre du temps à s'afficher
            print('🔵 [DEBUG] Appel de signIn() avec timeout de 60 secondes...');
            print('🔵 [DEBUG] ⏱️ Début de l\'attente de signIn()...');
            
            // Créer un Future pour signIn() avec logging
            final signInFuture = _googleSignIn.signIn();
            print('🔵 [DEBUG] Future signIn() créé, attente de la réponse...');
            
            // Ajouter un listener pour voir si quelque chose se passe
            signInFuture.then((result) {
              print('🔵 [DEBUG] signIn() a retourné une valeur: ${result != null ? "non null" : "null"}');
            }).catchError((error) {
              print('🔵 [DEBUG] signIn() a retourné une erreur dans then(): $error');
            });
            
            googleUser = await signInFuture.timeout(
              const Duration(seconds: 60),
              onTimeout: () {
                print('❌ [DEBUG] ⏱️ TIMEOUT après 60 secondes - l\'interface de connexion ne s\'est pas affichée');
                print('💡 [DEBUG] Cela signifie que signIn() n\'a jamais retourné de valeur');
                print('💡 [DEBUG] Vérifiez les logs Xcode pour des erreurs natives');
                print('💡 [DEBUG] L\'interface Google ne s\'affiche probablement pas du tout');
                throw TimeoutException("Délai d'attente dépassé pour Google Sign-In (60s)");
              },
            ).catchError((error, stackTrace) {
              print('❌ [DEBUG] Erreur capturée par catchError: $error');
              print('❌ [DEBUG] Type: ${error.runtimeType}');
              print('❌ [DEBUG] Stack trace catchError: $stackTrace');
              throw error;
            });
            
            print('🔵 [DEBUG] ⏱️ signIn() a terminé, traitement du résultat...');
            print('✅ [DEBUG] signIn() terminé avec succès');
            print('🔵 [DEBUG] Résultat signIn(): googleUser = ${googleUser != null ? "non null" : "null"}');
            if (googleUser != null) {
              print('🔵 [DEBUG] Utilisateur retourné: ${googleUser!.email ?? "email non disponible"}');
            } else {
              print('⚠️ [DEBUG] googleUser est null - l\'utilisateur a peut-être annulé ou l\'interface s\'est fermée');
            }
          } on PlatformException catch (e) {
            print('❌ [DEBUG] PlatformException lors de signIn():');
            print('   Code: ${e.code}');
            print('   Message: ${e.message}');
            print('   Details: ${e.details}');
            rethrow;
          } catch (e, stackTrace) {
            print('❌ [DEBUG] Erreur dans runZonedGuarded lors de signIn(): $e');
            print('❌ [DEBUG] Type: ${e.runtimeType}');
            print('❌ [DEBUG] Stack trace signIn(): $stackTrace');
            rethrow;
          }
        }, (error, stackTrace) {
          print('❌ [DEBUG] Erreur non capturée dans Zone: $error');
          print('❌ [DEBUG] Type: ${error.runtimeType}');
          print('❌ [DEBUG] Stack trace Zone: $stackTrace');
          // Re-lancer l'erreur pour qu'elle soit capturée par le catch externe
          throw error;
        });
      } on PlatformException catch (e) {
        print('❌ [DEBUG] PlatformException lors de l\'appel à signIn() (catch externe):');
        print('   Code: ${e.code}');
        print('   Message: ${e.message}');
        print('   Details: ${e.details}');
        print('💡 [DEBUG] SUGGESTIONS:');
        print('   1. Vérifiez que GoogleService-Info.plist est ajouté au projet Xcode');
        print('   2. Vérifiez que le Bundle ID correspond à celui configuré dans Google Cloud Console');
        print('   3. Vérifiez que l\'URL scheme dans Info.plist correspond au Client ID');
        print('   4. Vérifiez les logs Xcode pour plus de détails sur l\'erreur native');
        rethrow;
      } catch (e, stackTrace) {
        print('❌ [DEBUG] Erreur lors de l\'appel à signIn() (catch externe): $e');
        print('❌ [DEBUG] Type: ${e.runtimeType}');
        print('❌ [DEBUG] Stack trace externe: $stackTrace');
        print('💡 [DEBUG] Si c\'est un crash natif, vérifiez les logs Xcode');
        rethrow;
      }

      print('🔵 [DEBUG] Étape 2/7: Vérification du résultat...');
      if (googleUser == null) {
        print('⚠️ [DEBUG] Connexion annulée par l\'utilisateur (googleUser == null)');
        print('💡 [DEBUG] Raisons possibles:');
        print('   1. L\'utilisateur a fermé l\'interface Google sans sélectionner de compte');
        print('   2. L\'utilisateur a cliqué sur "Annuler" dans l\'interface Google');
        print('   3. L\'interface Google s\'est fermée automatiquement');
        print('💡 [DEBUG] Pour voir le token, vous devez sélectionner un compte Google dans l\'interface');
        
        // Essayer de récupérer un compte connecté silencieusement
        print('🔵 [DEBUG] Tentative de récupération silencieuse d\'un compte connecté...');
        try {
          final silentUser = await _googleSignIn.signInSilently();
          if (silentUser != null) {
            print('✅ [DEBUG] Compte trouvé en mode silencieux: ${silentUser.email}');
            print('💡 [DEBUG] Utilisation de ce compte pour continuer...');
            googleUser = silentUser;
          } else {
            print('⚠️ [DEBUG] Aucun compte connecté en mode silencieux');
            setState(() => _isGoogleLoading = false);
            return;
          }
        } catch (e) {
          print('⚠️ [DEBUG] Erreur lors de la récupération silencieuse: $e');
          setState(() => _isGoogleLoading = false);
          return;
        }
      }
      
      // Si on arrive ici, googleUser ne devrait plus être null
      if (googleUser == null) {
        print('❌ [DEBUG] googleUser est toujours null après vérification');
        setState(() => _isGoogleLoading = false);
        return;
      }

      // Après la vérification, on peut utiliser googleUser de manière sécurisée
      final user = googleUser!;
      
      print('✅ [DEBUG] Utilisateur Google connecté');
      print('🔵 [DEBUG] DisplayName: ${user.displayName}');
      print('🔵 [DEBUG] Email: ${user.email}');
      print('🔵 [DEBUG] Id: ${user.id}');

      print('🔵 [DEBUG] Étape 3/7: Récupération du token Google...');
      print('🔵 [DEBUG] Appel de user.authentication...');
      
      GoogleSignInAuthentication? googleAuth;
      try {
        googleAuth = await user.authentication.timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            print('❌ [DEBUG] Timeout lors de authentication');
            throw TimeoutException("Délai d'attente dépassé pour l'authentification Google");
          },
        );
        print('✅ [DEBUG] authentication() terminé avec succès');
      } catch (e, stackTrace) {
        print('❌ [DEBUG] Erreur lors de authentication(): $e');
        print('❌ [DEBUG] Stack trace authentication(): $stackTrace');
        rethrow;
      }
      
      print('🔵 [DEBUG] Étape 4/7: Extraction du token...');
      final idToken = googleAuth.idToken;
      final accessToken = googleAuth.accessToken;
      print('🔵 [DEBUG] idToken est null? ${idToken == null}');
      print('🔵 [DEBUG] accessToken est null? ${accessToken == null}');

      if (idToken == null) {
        print('❌ [DEBUG] ID Token Google est null');
        throw Exception("ID Token Google est null");
      }

      print('✅ [DEBUG] Token Google reçu (longueur: ${idToken.length})');
      if (accessToken != null) {
        print('✅ [DEBUG] Access Token Google reçu (longueur: ${accessToken.length})');
      }
      
      // Décoder le JWT pour voir l'audience (aud)
      try {
        final parts = idToken.split('.');
        if (parts.length >= 2) {
          // Décoder le payload (base64)
          final payload = parts[1];
          // Ajouter padding si nécessaire
          String normalizedPayload = payload;
          switch (payload.length % 4) {
            case 1:
              normalizedPayload += '===';
              break;
            case 2:
              normalizedPayload += '==';
              break;
            case 3:
              normalizedPayload += '=';
              break;
          }
          final decodedPayload = utf8.decode(base64Decode(normalizedPayload));
          final payloadJson = jsonDecode(decodedPayload);
          print('🔵 [DEBUG] Token JWT décodé - Audience (aud): ${payloadJson['aud']}');
          print('🔵 [DEBUG] Token JWT décodé - Issuer (iss): ${payloadJson['iss']}');
          print('🔵 [DEBUG] Token JWT décodé - Email: ${payloadJson['email']}');
          print('💡 [DEBUG] Le backend doit vérifier ce token avec le Client ID Web: ${_googleServerClientId}');
        }
      } catch (e) {
        print('⚠️ [DEBUG] Impossible de décoder le JWT: $e');
      }

      print('🔵 [DEBUG] Étape 5/7: Préparation de la requête HTTP...');
      print('🔵 [DEBUG] Affichage du token par parties...');
      const chunkSize = 200;
      final totalParts = (idToken.length / chunkSize).ceil();
      print('🔵 [DEBUG] Token divisé en $totalParts partie(s) de $chunkSize caractères max');
      for (int i = 0; i < idToken.length; i += chunkSize) {
        final partNumber = (i ~/ chunkSize) + 1;
        final end = (i + chunkSize < idToken.length) ? i + chunkSize : idToken.length;
        final part = idToken.substring(i, end);
        print('📄 [DEBUG] Token partie $partNumber/$totalParts (caractères ${i + 1}-$end): $part');
      }
      print('✅ [DEBUG] Affichage du token terminé');

      print('🔵 [DEBUG] Encodage du body JSON...');
      String requestBody;
      try {
        requestBody = jsonEncode({'code': idToken});
        print('✅ [DEBUG] Body JSON encodé (longueur: ${requestBody.length})');
      } catch (e, stackTrace) {
        print('❌ [DEBUG] Erreur lors de l\'encodage JSON: $e');
        print('❌ [DEBUG] Stack trace encodage: $stackTrace');
        rethrow;
      }
      
      print('🔵 [DEBUG] Étape 6/7: Envoi de la requête au backend...');
      print('🔵 [DEBUG] URL: https://www.9m2.coffee/mobile/login/google');
      print('🔵 [DEBUG] Méthode: POST');
      print('🔵 [DEBUG] Headers: Content-Type: application/json');
      
      http.Response response;
      try {
        response = await http
            .post(
          Uri.parse('https://www.9m2.coffee/mobile/login/google'),
          headers: {'Content-Type': 'application/json'},
          body: requestBody,
        )
            .timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            print('❌ [DEBUG] Timeout lors de la requête HTTP');
            throw TimeoutException("Délai d'attente dépassé pour le backend");
          },
        );
        print('✅ [DEBUG] Requête HTTP terminée avec succès');
      } catch (e, stackTrace) {
        print('❌ [DEBUG] Erreur lors de la requête HTTP: $e');
        print('❌ [DEBUG] Stack trace HTTP: $stackTrace');
        rethrow;
      }

      stopwatch.stop();
      print('✅ [DEBUG] Réponse reçue en ${stopwatch.elapsedMilliseconds}ms');
      print('🔵 [DEBUG] Status Code : ${response.statusCode}');
      print('🔵 [DEBUG] Réponse brute (${response.body.length} caractères): ${response.body}');

      print('🔵 [DEBUG] Étape 7/7: Traitement de la réponse...');
      if (response.statusCode == 200) {
        print('✅ [DEBUG] Status 200 - Parsing de la réponse JSON...');
        Map<String, dynamic> data;
        try {
          data = jsonDecode(response.body) as Map<String, dynamic>;
          print('✅ [DEBUG] JSON parsé avec succès');
          print('🔵 [DEBUG] Clés dans la réponse: ${data.keys.join(", ")}');
        } catch (e, stackTrace) {
          print('❌ [DEBUG] Erreur lors du parsing JSON: $e');
          print('❌ [DEBUG] Stack trace parsing: $stackTrace');
          print('❌ [DEBUG] Réponse body: ${response.body}');
          throw Exception("Réponse invalide du serveur (JSON invalide)");
        }

        print('🔵 [DEBUG] Vérification de la présence du token...');
        if (data['token'] == null) {
          print('❌ [DEBUG] JWT manquant dans la réponse');
          print('🔵 [DEBUG] Données reçues: $data');
          throw Exception("JWT manquant dans la réponse du serveur");
        }

        final jwtToken = data['token'] as String;
        if (jwtToken.isEmpty) {
          print('❌ [DEBUG] JWT vide dans la réponse');
          throw Exception("JWT vide dans la réponse du serveur");
        }
        print('✅ [DEBUG] JWT reçu (longueur: ${jwtToken.length})');

        for (int i = 0; i < jwtToken.length; i += chunkSize) {
          final end = (i + chunkSize < jwtToken.length) ? i + chunkSize : jwtToken.length;
          print('JWT (part ${i ~/ chunkSize + 1}): ${jwtToken.substring(i, end)}');
        }

        print('🔵 [DEBUG] Sauvegarde des tokens...');
        // ✅ Sauvegarde via AuthService (vérifie si refresh_token existe)
        final refreshToken = data['refresh_token'] as String? ?? jwtToken; // Fallback sur le même token si pas de refresh
        try {
          await AuthService.saveTokens(jwtToken, refreshToken);
          print('✅ [DEBUG] JWT sauvegardé via AuthService');
        } catch (e, stackTrace) {
          print('❌ [DEBUG] Erreur lors de la sauvegarde des tokens: $e');
          print('❌ [DEBUG] Stack trace sauvegarde: $stackTrace');
          rethrow;
        }

        print('🔵 [DEBUG] Vérification du mounted state...');
        if (!mounted) {
          print('⚠️ [DEBUG] Widget non monté, arrêt de la navigation');
          return;
        }
        
        print('🔵 [DEBUG] Navigation vers HomeScreen...');
        try {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
          print('✅ [DEBUG] Navigation réussie');
        } catch (e, stackTrace) {
          print('❌ [DEBUG] Erreur lors de la navigation: $e');
          print('❌ [DEBUG] Stack trace navigation: $stackTrace');
          rethrow;
        }
      } else {
        // Essayer de parser le message d'erreur du serveur
        String errorMessage = "Erreur lors de la connexion";
        try {
          final errorData = jsonDecode(response.body);
          errorMessage = errorData['message'] ?? errorData['error'] ?? "Erreur HTTP ${response.statusCode}";
        } catch (e) {
          errorMessage = "Erreur HTTP ${response.statusCode}";
        }
        throw Exception(errorMessage);
      }
    } on http.ClientException catch (e, stackTrace) {
      print('❌ [DEBUG] Erreur réseau (ClientException): $e');
      print('❌ [DEBUG] Stack trace ClientException: $stackTrace');
      if (mounted) {
        _showError('Pas de connexion internet');
      }
    } on FormatException catch (e, stackTrace) {
      print('❌ [DEBUG] Erreur JSON (FormatException): $e');
      print('❌ [DEBUG] Stack trace FormatException: $stackTrace');
      if (mounted) {
        _showError('Réponse invalide du serveur');
      }
    } on TimeoutException catch (e, stackTrace) {
      print('❌ [DEBUG] Timeout (TimeoutException): $e');
      print('❌ [DEBUG] Stack trace TimeoutException: $stackTrace');
      if (mounted) {
        _showError('L\'interface de connexion Google ne s\'est pas affichée. Vérifiez votre connexion internet et réessayez.');
      }
    } on PlatformException catch (e, stackTrace) {
      print('❌ [DEBUG] Erreur plateforme (PlatformException): $e');
      print('❌ [DEBUG] Code: ${e.code}');
      print('❌ [DEBUG] Message: ${e.message}');
      print('❌ [DEBUG] Détails: ${e.details}');
      print('❌ [DEBUG] Stack trace PlatformException: $stackTrace');
      
      // Vérifier si c'est l'erreur redirect_uri
      final errorMessage = e.message ?? '';
      final errorDetails = e.details?.toString() ?? '';
      if (errorMessage.contains('redirect_uri') || 
          errorMessage.contains('invalid_request') ||
          errorDetails.contains('redirect_uri')) {
        print('💡 [DEBUG] ERREUR REDIRECT_URI DÉTECTÉE');
        print('💡 [DEBUG] SOLUTION: Créez un Client ID Web dans Google Cloud Console');
        print('💡 [DEBUG] Voir les instructions dans: GOOGLE_SIGNIN_SETUP.md');
        print('💡 [DEBUG] 1. Allez dans Google Cloud Console > APIs & Services > Credentials');
        print('💡 [DEBUG] 2. Créez un Client ID de type "Web application"');
        print('💡 [DEBUG] 3. Ajoutez le redirect URI: com.googleusercontent.apps.641148541518-1rh1k5bhoaj1qv6qj57ot3del49svg3t:/');
        print('💡 [DEBUG] 4. Configurez _googleServerClientId dans register_screen.dart avec le Client ID Web');
      }
      
      if (mounted) {
        if (errorMessage.contains('redirect_uri') || errorMessage.contains('invalid_request')) {
          _showError('Erreur de configuration Google (redirect_uri). Consultez GOOGLE_SIGNIN_SETUP.md pour la solution.');
        } else {
          _showError('Erreur de configuration Google. Veuillez réessayer.');
        }
      }
    } catch (e, stackTrace) {
      print('❌ [DEBUG] Erreur inattendue (catch général): $e');
      print('❌ [DEBUG] Type d\'erreur: ${e.runtimeType}');
      print('❌ [DEBUG] Stack trace complet: $stackTrace');
      if (mounted) {
        // Extraire un message d'erreur plus lisible
        String errorMessage = 'Échec de connexion Google';
        if (e.toString().contains('PlatformException')) {
          errorMessage = 'Erreur de configuration Google. Veuillez réessayer.';
        } else if (e.toString().contains('sign_in_failed')) {
          errorMessage = 'Échec de la connexion Google. Veuillez réessayer.';
        } else if (e.toString().isNotEmpty) {
          // Prendre seulement la partie avant le premier ':'
          final errorStr = e.toString();
          errorMessage = errorStr.contains(':') 
              ? errorStr.split(':').first.trim()
              : errorStr;
        }
        _showError(errorMessage);
      }
    } finally {
      print('🔵 [DEBUG] Bloc finally exécuté');
      if (mounted) {
        print('🔵 [DEBUG] Réinitialisation de _isGoogleLoading = false');
        setState(() => _isGoogleLoading = false);
        print('✅ [DEBUG] État de chargement réinitialisé');
      } else {
        print('⚠️ [DEBUG] Widget non monté, impossible de réinitialiser l\'état');
      }
    }
  }

  void _showError(String message) {
    // Afficher uniquement dans la console
    print('❌ ERREUR: $message');
  }

  /// Génère un nonce aléatoire pour Apple Sign-In
  String _generateNonce([int length = 32]) {
    const charset = '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(length, (_) => charset[random.nextInt(charset.length)]).join();
  }

  /// Génère le SHA256 hash du nonce
  String _sha256ofString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _handleAppleSignIn() async {
    if (_isAppleLoading) {
      print('Apple Sign-In déjà en cours...');
      return;
    }

    // Vérifier que nous sommes sur iOS
    if (!Platform.isIOS) {
      _showError('Apple Sign-In est uniquement disponible sur iOS');
      return;
    }

    setState(() => _isAppleLoading = true);
    print('Début de la connexion Apple...');

    try {
      // Vérifier si Apple Sign-In est disponible
      final isAvailable = await SignInWithApple.isAvailable();
      if (!isAvailable) {
        if (mounted) {
          setState(() => _isAppleLoading = false);
          _showError("Apple Sign-In n'est pas disponible sur cet appareil");
        }
        return;
      }

      // Générer le nonce et son hash
      final rawNonce = _generateNonce();
      final nonce = _sha256ofString(rawNonce);

      print('Tentative de connexion Apple...');
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonce,
      );

      print('Utilisateur Apple connecté : ${appleCredential.userIdentifier}');

      // Vérifier que identityToken n'est pas null
      if (appleCredential.identityToken == null) {
        throw Exception("Identity Token Apple est null");
      }

      print('Identity Token reçu (longueur: ${appleCredential.identityToken!.length})');
      print('Authorization Code: ${appleCredential.authorizationCode != null ? "présent" : "null"}');
      print('Email: ${appleCredential.email ?? "non fourni"}');

      // Préparer les données pour le backend
      // Le backend peut attendre différents formats. Essayons plusieurs variantes :
      // 1. 'code' (comme Google Sign-In pour cohérence)
      // 2. 'identityToken' (camelCase)
      // 3. 'id_token' (OAuth standard)
      // 4. 'identity_token' (snake_case complet)
      final requestData = <String, dynamic>{
        'code': appleCredential.identityToken, // Format comme Google (cohérent)
        'identityToken': appleCredential.identityToken, // Format camelCase
        'id_token': appleCredential.identityToken, // Format OAuth standard
        'identity_token': appleCredential.identityToken, // Format snake_case complet
        if (appleCredential.authorizationCode != null)
          'authorizationCode': appleCredential.authorizationCode,
        if (appleCredential.userIdentifier != null)
          'userIdentifier': appleCredential.userIdentifier,
        if (appleCredential.email != null) 'email': appleCredential.email,
        if (appleCredential.givenName != null) 'givenName': appleCredential.givenName,
        if (appleCredential.familyName != null) 'familyName': appleCredential.familyName,
      };

      final requestBody = jsonEncode(requestData);
      print('Corps de la requête préparé (longueur: ${requestBody.length})');
      print('Champs envoyés: ${requestData.keys.join(", ")}');
      // Afficher un aperçu du JSON (sans le token complet pour la sécurité)
      print('Aperçu requête: ${requestBody.substring(0, requestBody.length > 200 ? 200 : requestBody.length)}...');
      print('Envoi des données au backend...');
      final response = await http
          .post(
        Uri.parse('https://www.9m2.coffee/mobile/login/apple'),
        headers: {'Content-Type': 'application/json'},
        body: requestBody,
      )
          .timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException("Délai d'attente dépassé pour le backend");
        },
      );

      print('Réponse reçue : ${response.statusCode}');
      print('Réponse brute : ${response.body}');

      if (response.statusCode == 200) {
        Map<String, dynamic> data;
        try {
          data = jsonDecode(response.body) as Map<String, dynamic>;
        } catch (e) {
          print('Erreur lors du parsing JSON: $e');
          print('Réponse body: ${response.body}');
          throw Exception("Réponse invalide du serveur (JSON invalide)");
        }

        if (data['token'] == null) {
          throw Exception("JWT manquant dans la réponse du serveur");
        }

        final jwtToken = data['token'] as String;
        if (jwtToken.isEmpty) {
          throw Exception("JWT vide dans la réponse du serveur");
        }
        print('JWT reçu (longueur: ${jwtToken.length})');

        // ✅ Sauvegarde via AuthService
        final refreshToken = data['refresh_token'] as String? ?? jwtToken;
        await AuthService.saveTokens(jwtToken, refreshToken);
        print('JWT sauvegardé via AuthService');

        if (!mounted) return;
        print('Redirection vers HomeScreen...');
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        // Gérer les erreurs HTTP spécifiques
        String errorMessage = "Erreur lors de la connexion Apple";
        if (response.statusCode == 405) {
          errorMessage = "Erreur 405: L'endpoint /mobile/login/apple n'accepte pas la méthode POST ou n'existe pas.";
          print('⚠️ ENDPOINT APPLE SIGN-IN: L\'endpoint /mobile/login/apple retourne 405 (Method Not Allowed)');
          print('💡 SUGGESTIONS:');
          print('   1. Vérifiez que l\'endpoint existe sur le backend');
          print('   2. Vérifiez que l\'endpoint accepte la méthode POST');
          print('   3. Vérifiez si l\'URL correcte est /api/login/apple ou une autre route');
          print('   4. Contactez l\'équipe backend pour confirmer l\'endpoint Apple Sign-In');
        } else if (response.statusCode == 404) {
          errorMessage = "Erreur 404: L'endpoint /mobile/login/apple n'existe pas sur le serveur.";
          print('⚠️ ENDPOINT APPLE SIGN-IN: L\'endpoint /mobile/login/apple n\'existe pas (404)');
          print('💡 L\'endpoint Apple Sign-In n\'est peut-être pas encore implémenté sur le backend');
        } else {
          // Essayer de parser le message d'erreur du serveur
          try {
            final errorData = jsonDecode(response.body);
            errorMessage = errorData['message'] ?? errorData['error'] ?? "Erreur HTTP ${response.statusCode}";
          } catch (e) {
            errorMessage = "Erreur HTTP ${response.statusCode}";
          }
        }
        print('❌ Erreur serveur Apple Sign-In (${response.statusCode}): $errorMessage');
        throw Exception(errorMessage);
      }
    } on SignInWithAppleAuthorizationException catch (e) {
      print('Erreur Apple Sign-In : $e');
      if (e.code == AuthorizationErrorCode.canceled) {
        if (mounted) {
          _showError('Connexion annulée');
        }
      } else {
        if (mounted) {
          _showError('Erreur lors de la connexion Apple : ${e.message ?? e.toString()}');
        }
      }
    } on http.ClientException catch (e) {
      print('Erreur réseau : $e');
      if (mounted) {
        _showError('Pas de connexion internet');
      }
    } on FormatException catch (e) {
      print('Erreur JSON : $e');
      if (mounted) {
        _showError('Réponse invalide du serveur');
      }
    } on TimeoutException catch (e) {
      print('Timeout : $e');
      if (mounted) {
        _showError('Délai d\'attente dépassé. Veuillez réessayer.');
      }
    } catch (e, stackTrace) {
      print('Erreur inattendue : $e');
      print('Stack trace : $stackTrace');
      if (mounted) {
        // Extraire un message d'erreur plus lisible
        String errorMessage = 'Échec de connexion Apple';
        if (e.toString().contains('PlatformException')) {
          errorMessage = 'Erreur de configuration Apple. Veuillez réessayer.';
        } else if (e.toString().isNotEmpty) {
          // Prendre seulement la partie avant le premier ':'
          final errorStr = e.toString();
          errorMessage = errorStr.contains(':') 
              ? errorStr.split(':').first.trim()
              : errorStr;
        }
        _showError(errorMessage);
      }
    } finally {
      if (mounted) {
        setState(() => _isAppleLoading = false);
        print('État de chargement Apple réinitialisé');
      }
    }
  }


  @override
  void dispose() {
    print('Disposing RegisterScreen...');
    _googleSignIn.signOut().catchError((e) => print('Erreur déconnexion Google : $e'));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.black54;
    final primaryColor = theme.colorScheme.primary;
    final cardColor = theme.cardColor;
    final borderColor = isDark ? Colors.grey.shade700 : Colors.grey;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          onPressed: () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const HomeScreen()),
            );
          },
          icon: Image.asset(
            'assets/Vector.png', // Ton icône dans les assets
            width: 24,
            height: 24,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 0),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  'assets/coffee_cup.png',
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Welcome to 9m² Coffee',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Discover and enjoy the finest coffee selections '
                    'crafted for your perfect daily brew experience.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: subtitleColor,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),
              // Afficher le bouton Apple uniquement sur iOS
              if (Platform.isIOS)
                _buildSocialButton(
                  icon: Icons.apple,
                  text: 'Continue with Apple',
                  color: primaryColor,
                  textColor: Colors.white,
                  iconSize: 24,
                  onPressed: _isAppleLoading ? null : _handleAppleSignIn,
                  isLoading: _isAppleLoading,
                ),
              _buildSocialButton(
                assetIcon: 'assets/google.png',
                text: 'Continue with Google',
                color: cardColor,
                textColor: textColor,
                borderColor: borderColor,
                iconSize: 24,
                onPressed: _isGoogleLoading ? null : _handleGoogleSignIn,
                isLoading: _isGoogleLoading,
              ),

              _buildSocialButton(
                icon: Icons.email_outlined,
                text: 'Continue with Email',
                color: cardColor,
                textColor: textColor,
                borderColor: borderColor,
                iconSize: 24,
                onPressed: () {
                  print('Navigation vers LoginScreen');
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSocialButton({
    String? assetIcon,
    IconData? icon,
    required String text,
    required Color color,
    required Color textColor,
    Color? borderColor,
    double iconSize = 24,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          onPressed: isLoading
              ? null
              : () {
            print('Bouton cliqué : $text');
            onPressed?.call();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            side: borderColor != null ? BorderSide(color: borderColor, width: 1.2) : BorderSide.none,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            elevation: 0,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (!isLoading)
                Positioned(
                  left: 16,
                  child: assetIcon != null
                      ? Image.asset(assetIcon, width: iconSize, height: iconSize)
                      : Icon(icon, color: textColor, size: iconSize),
                ),
              Center(
                child: isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(textColor),
                        ),
                      )
                    : Text(
                        text,
                        style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

