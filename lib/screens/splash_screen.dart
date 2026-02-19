import 'dart:async';
import 'package:flutter/material.dart';
import 'onboarding_screen.dart';
import 'home_screen.dart';
import '../services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuthAndNavigate();
  }

  /// Vérifie si un token existe et redirige vers la page appropriée
  Future<void> _checkAuthAndNavigate() async {
    // Attendre un peu pour l'animation de splash
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;

    // Vérifier si un token existe
    final token = await AuthService.getAccessToken();

    if (token != null && token.isNotEmpty) {
      // Si un token existe, l'utilisateur est déjà connecté
      // Rediriger directement vers HomeScreen
      print('🔑 Token trouvé, redirection vers HomeScreen');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } else {
      // Si pas de token, aller vers l'onboarding
      print('🚫 Aucun token, redirection vers OnboardingScreen');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const OnboardingScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ✅ Background image
          Image.asset(
            'assets/bg_pattern.png', // ton image de fond
            fit: BoxFit.cover,
          ),

          // ✅ Logo ou icône centré
          Center(
            child: Image.asset(
              'assets/logo.png', // ton logo ou icône
              width: 150,
              height: 150,
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }
}
