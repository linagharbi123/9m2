import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  static const String _keyPrefix = 'cache_';
  static const String _timestampPrefix = 'cache_timestamp_';
  static const Duration _cacheDuration = Duration(hours: 1); // Cache valide pendant 1 heure

  // Vérifier si le cache existe et est valide
  static Future<bool> _isCacheValid(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestampKey = '$_timestampPrefix$key';
      final timestamp = prefs.getInt(timestampKey);
      
      if (timestamp == null) return false;
      
      final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final now = DateTime.now();
      
      return now.difference(cacheTime) < _cacheDuration;
    } catch (e) {
      print('Erreur vérification cache: $e');
      return false;
    }
  }

  // Récupérer les données du cache
  static Future<dynamic> get(String key) async {
    try {
      if (!await _isCacheValid(key)) {
        return null;
      }
      
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = '$_keyPrefix$key';
      final cachedData = prefs.getString(cacheKey);
      
      if (cachedData != null) {
        return json.decode(cachedData);
      }
    } catch (e) {
      print('Erreur récupération cache: $e');
    }
    return null;
  }

  // Sauvegarder les données dans le cache
  static Future<void> set(String key, dynamic data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = '$_keyPrefix$key';
      final timestampKey = '$_timestampPrefix$key';
      
      await prefs.setString(cacheKey, json.encode(data));
      await prefs.setInt(timestampKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      print('Erreur sauvegarde cache: $e');
    }
  }

  // Récupérer les catégories principales depuis le cache ou null
  static Future<List<Map<String, dynamic>>?> getMainCategories() async {
    final cached = await get('main_categories');
    if (cached != null && cached is List) {
      return cached.cast<Map<String, dynamic>>();
    }
    return null;
  }

  // Sauvegarder les catégories principales
  static Future<void> setMainCategories(List<Map<String, dynamic>> categories) async {
    await set('main_categories', categories);
  }

  // Récupérer les sous-catégories depuis le cache ou null
  static Future<List<Map<String, dynamic>>?> getSubCategories() async {
    final cached = await get('sub_categories');
    if (cached != null && cached is List) {
      return cached.cast<Map<String, dynamic>>();
    }
    return null;
  }

  // Sauvegarder les sous-catégories
  static Future<void> setSubCategories(List<Map<String, dynamic>> subCategories) async {
    await set('sub_categories', subCategories);
  }

  // Récupérer les produits d'une catégorie depuis le cache ou null
  static Future<List<Map<String, dynamic>>?> getProductsByCategory(int categoryId) async {
    final cached = await get('products_category_$categoryId');
    if (cached != null && cached is List) {
      return cached.cast<Map<String, dynamic>>();
    }
    return null;
  }

  // Sauvegarder les produits d'une catégorie
  static Future<void> setProductsByCategory(int categoryId, List<Map<String, dynamic>> products) async {
    await set('products_category_$categoryId', products);
  }

  // Récupérer les détails d'un produit depuis le cache ou null
  static Future<Map<String, dynamic>?> getProduct(int productId) async {
    final cached = await get('product_$productId');
    if (cached != null && cached is Map) {
      return Map<String, dynamic>.from(cached);
    }
    return null;
  }

  // Sauvegarder les détails d'un produit
  static Future<void> setProduct(int productId, Map<String, dynamic> product) async {
    await set('product_$productId', product);
  }

  // Vider le cache pour une clé spécifique
  static Future<void> clear(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = '$_keyPrefix$key';
      final timestampKey = '$_timestampPrefix$key';
      await prefs.remove(cacheKey);
      await prefs.remove(timestampKey);
    } catch (e) {
      print('Erreur suppression cache: $e');
    }
  }

  // Vider tout le cache
  static Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith(_keyPrefix) || key.startsWith(_timestampPrefix)) {
          await prefs.remove(key);
        }
      }
    } catch (e) {
      print('Erreur suppression cache complet: $e');
    }
  }
}


