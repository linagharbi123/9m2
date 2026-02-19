import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class FavoriteProduct {
  final int id;
  final String name;
  final double price;
  final String? image;

  const FavoriteProduct({
    required this.id,
    required this.name,
    required this.price,
    this.image,
  });

  factory FavoriteProduct.fromMap(Map<String, dynamic> map) {
    return FavoriteProduct(
      id: map['id'] is int ? map['id'] as int : int.tryParse(map['id']?.toString() ?? '') ?? 0,
      name: map['name']?.toString() ?? 'Product',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      image: map['image']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'image': image,
    };
  }
}

class FavoriteService {
  static const String _favoritesKey = 'favorite_products';

  static Future<List<FavoriteProduct>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_favoritesKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => FavoriteProduct.fromMap(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<bool> isFavorite(int productId) async {
    final favorites = await getFavorites();
    return favorites.any((item) => item.id == productId);
  }

  static Future<void> addFavorite(FavoriteProduct product) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = await getFavorites();

    if (favorites.any((item) => item.id == product.id)) return;

    favorites.insert(0, product);
    await prefs.setString(
      _favoritesKey,
      jsonEncode(favorites.map((item) => item.toMap()).toList()),
    );
  }

  static Future<void> removeFavorite(int productId) async {
    final prefs = await SharedPreferences.getInstance();
    final favorites = await getFavorites();
    favorites.removeWhere((item) => item.id == productId);
    await prefs.setString(
      _favoritesKey,
      jsonEncode(favorites.map((item) => item.toMap()).toList()),
    );
  }
}

