import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CartItem {
  final String id;
  final int productId;
  final String name;
  final String? image;
  final String size;
  final String temperature;
  final double price;
  int quantity;

  // CHANGEMENT : on stocke maintenant { categoryId: [{id: 45, name: "Extra sucre"}, ...] }
  final Map<int, List<Map<String, dynamic>>> complementarySelections;

  CartItem({
    required this.id,
    required this.productId,
    required this.name,
    this.image,
    required this.size,
    required this.temperature,
    required this.price,
    this.quantity = 1,
    required this.complementarySelections,
  });

  factory CartItem.fromMap(Map<String, dynamic> map) {
    final compSelections = <int, List<Map<String, dynamic>>>{};
    if (map['complementarySelections'] != null) {
      final compMap = Map<String, dynamic>.from(map['complementarySelections'] as Map);
      compMap.forEach((key, value) {
        final catId = int.parse(key);
        final List<dynamic> list = value as List<dynamic>;
        compSelections[catId] = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      });
    }

    return CartItem(
      id: map['id']?.toString() ?? '',
      productId: map['productId'] is int ? map['productId'] as int : int.tryParse(map['productId']?.toString() ?? '') ?? 0,
      name: map['name']?.toString() ?? 'Product',
      image: map['image']?.toString(),
      size: map['size']?.toString() ?? 'M',
      temperature: map['temperature']?.toString() ?? 'S',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      quantity: map['quantity'] is int ? map['quantity'] as int : int.tryParse(map['quantity']?.toString() ?? '1') ?? 1,
      complementarySelections: compSelections,
    );
  }

  Map<String, dynamic> toMap() {
    final compMap = <String, dynamic>{};
    complementarySelections.forEach((catId, items) {
      compMap[catId.toString()] = items;
    });
    return {
      'id': id,
      'productId': productId,
      'name': name,
      'image': image,
      'size': size,
      'temperature': temperature,
      'price': price,
      'quantity': quantity,
      'complementarySelections': compMap,
    };
  }

  CartItem copyWith({
    String? id,
    int? productId,
    String? name,
    String? image,
    String? size,
    String? temperature,
    double? price,
    int? quantity,
    Map<int, List<Map<String, dynamic>>>? complementarySelections,
  }) {
    return CartItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      image: image ?? this.image,
      size: size ?? this.size,
      temperature: temperature ?? this.temperature,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      complementarySelections: complementarySelections ?? this.complementarySelections,
    );
  }
}

class CartService {
  static const String _cartKey = 'cart_items';

  static Future<List<CartItem>> getCartItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cartKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => CartItem.fromMap(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> addToCart(CartItem item) async {
    final prefs = await SharedPreferences.getInstance();
    final cartItems = await getCartItems();
    final existingIndex = cartItems.indexWhere((i) => i.id == item.id);
    if (existingIndex >= 0) {
      cartItems[existingIndex].quantity += item.quantity;
    } else {
      cartItems.add(item);
    }
    await prefs.setString(
      _cartKey,
      jsonEncode(cartItems.map((item) => item.toMap()).toList()),
    );
  }

  static Future<void> removeFromCart(String itemId) async {
    final prefs = await SharedPreferences.getInstance();
    final cartItems = await getCartItems();
    cartItems.removeWhere((item) => item.id == itemId);
    await prefs.setString(
      _cartKey,
      jsonEncode(cartItems.map((item) => item.toMap()).toList()),
    );
  }

  static Future<void> updateQuantity(String itemId, int quantity) async {
    final prefs = await SharedPreferences.getInstance();
    final cartItems = await getCartItems();
    final itemIndex = cartItems.indexWhere((item) => item.id == itemId);
    if (itemIndex >= 0) {
      if (quantity <= 0) {
        cartItems.removeAt(itemIndex);
      } else {
        cartItems[itemIndex].quantity = quantity;
      }
      await prefs.setString(
        _cartKey,
        jsonEncode(cartItems.map((item) => item.toMap()).toList()),
      );
    }
  }

  static Future<void> clearCart() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cartKey);
  }

  static Future<int> getCartItemCount() async {
    final List<CartItem> items = await getCartItems();
    return items.fold<int>(0, (sum, item) => sum + item.quantity);
  }

  static Future<double> getTotalPrice() async {
    final List<CartItem> items = await getCartItems();
    return items.fold<double>(0.0, (sum, item) => sum + (item.price * item.quantity));
  }
}