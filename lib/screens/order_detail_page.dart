import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import 'register_screen.dart';
import 'cart_page.dart';
import 'package:fluttertoast/fluttertoast.dart';

class OrderDetailPage extends StatefulWidget {
  final String orderId;
  final String date;
  final String pickup;
  final String total;
  final String paymentMethod;
  final String status;

  const OrderDetailPage({
    Key? key,
    required this.orderId,
    required this.date,
    required this.pickup,
    required this.total,
    required this.paymentMethod,
    required this.status,
  }) : super(key: key);

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  bool _isLoading = true;
  bool _isAuthenticated = false;
  Map<String, dynamic>? orderData;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkAuthenticationAndFetchOrder();
  }

  Future<void> _checkAuthenticationAndFetchOrder() async {
    final token = await AuthService.getAccessToken();
    if (!mounted) return;

    if (token == null || token.isEmpty) {
      setState(() {
        _isLoading = false;
        _isAuthenticated = false;
      });
      _redirectToLogin();
      return;
    }

    setState(() => _isAuthenticated = true);
    await _fetchOrderDetails(token);
  }

  Future<void> _fetchOrderDetails(String token) async {
    try {
      final response = await http.get(
        Uri.parse('https://www.9m2.coffee/api/view-order/${widget.orderId}'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        setState(() {
          orderData = jsonResponse['order'] as Map<String, dynamic>;
          _isLoading = false;
        });
      } else if (response.statusCode == 401) {
        final refreshed = await AuthService.refreshToken();
        if (refreshed && mounted) {
          final newToken = await AuthService.getAccessToken();
          if (newToken != null) await _fetchOrderDetails(newToken);
        } else {
          _redirectToLogin();
        }
      } else {
        setState(() {
          _errorMessage = 'Erreur ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Connexion échouée';
          _isLoading = false;
        });
      }
    }
  }

  void _redirectToLogin() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
  }

  String _formatDate(String? dateTime) {
    if (dateTime == null) return widget.date;
    final parts = dateTime.split(' ');
    if (parts.length < 2) return dateTime;
    final time = parts[1].substring(0, 5);
    return '${parts[0]} à $time';
  }

  // Convertir la taille depuis le format de commande vers le format du panier
  String _convertSizeToCartFormat(String? size) {
    if (size == null || size.isEmpty) return 'M';
    if (size == 'S' || size == 'Small') return 'S';
    if (size == 'M' || size == 'Medium') return 'M';
    if (size == 'L' || size == 'Large') return 'L';
    return size;
  }

  // Convertir la température depuis le format de commande vers le format du panier
  String _convertTemperatureToCartFormat(String? temp) {
    if (temp == null || temp.isEmpty) return 'S';
    if (temp == 'C' || temp == 'Cold') return 'C';
    if (temp == 'H' || temp == 'Hot') return 'H';
    if (temp == 'S' || temp == 'Standard') return 'S';
    return temp;
  }

  // Construire les complémentaires pour le panier
  Map<int, List<Map<String, dynamic>>> _buildComplementariesForCart(List<dynamic> details) {
    final Map<int, List<Map<String, dynamic>>> complementarySelections = {};
    
    if (details.isEmpty) return complementarySelections;

    // Si les détails contiennent categoryId, les utiliser
    // Sinon, regrouper tous les complémentaires dans une catégorie par défaut (0)
    int defaultCategoryId = 0;
    
    for (final detail in details) {
      final categoryIdRaw = detail['categoryId'] ?? detail['productComplementaryCategoriesId'];
      int categoryId = defaultCategoryId;
      
      if (categoryIdRaw != null) {
        if (categoryIdRaw is int) {
          categoryId = categoryIdRaw;
        } else {
          categoryId = int.tryParse(categoryIdRaw.toString()) ?? defaultCategoryId;
        }
      }

      final compIdRaw = detail['id'] ?? detail['complementaryId'];
      final int? compId = compIdRaw is int ? compIdRaw : int.tryParse(compIdRaw?.toString() ?? '');
      if (compId == null) continue;

      final compName = detail['name'] ?? detail['complementaryName'] ?? 'Complement';
      final compPrice = (detail['price'] as num?)?.toDouble() ?? 0.0;
      final compQty = detail['quantity'] is int ? detail['quantity'] as int : int.tryParse(detail['quantity']?.toString() ?? '1') ?? 1;

      if (!complementarySelections.containsKey(categoryId)) {
        complementarySelections[categoryId] = [];
      }

      // Ajouter le complémentaire avec sa quantité (dupliquer selon la quantité pour correspondre à la logique du panier)
      for (int i = 0; i < compQty; i++) {
        complementarySelections[categoryId]!.add({
          'id': compId,
          'name': compName,
          'price': compPrice,
          'quantity': 1,
        });
      }
    }

    return complementarySelections;
  }

  // Générer un ID unique pour un item du panier
  String _generateCartItemId(int productId, String size, String temperature, Map<int, List<Map<String, dynamic>>> complementaries) {
    final complementaryKey = complementaries.entries
        .map((e) => '${e.key}:${e.value.map((c) => c['id']).toList()..sort()}')
        .toList()..sort();
    return '$productId-$size-$temperature-${complementaryKey.join(',')}';
  }

  Future<void> _reorder() async {
    if (orderData == null) return;

    final order = orderData!;
    Map<String, dynamic> groupedProducts = {};
    final raw = order['groupedProducts'];

    if (raw is Map) {
      groupedProducts = Map<String, dynamic>.from(raw);
    } else if (raw is List) {
      groupedProducts = {};
    }

    if (groupedProducts.isEmpty) {
      if (!mounted) return;
      Fluttertoast.showToast(
        msg: "Aucun produit à réordonner",
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
      );
      return;
    }

    try {
      int itemsAdded = 0;

      // Parcourir tous les produits de la commande
      for (final entry in groupedProducts.entries) {
        final main = entry.value['main'] as Map<String, dynamic>;
        final details = (entry.value['details'] as List<dynamic>?) ?? [];

        // Extraire les données du produit principal
        final productIdRaw = main['productId'] ?? main['id'];
        final int? productId = productIdRaw is int ? productIdRaw : int.tryParse(productIdRaw?.toString() ?? '');
        if (productId == null || productId == 0) continue;

        final String name = main['name'] ?? 'Product';
        final double price = (main['price'] as num?)?.toDouble() ?? 0.0;
        final int quantity = main['quantity'] is int ? main['quantity'] as int : int.tryParse(main['quantity']?.toString() ?? '1') ?? 1;
        final String size = _convertSizeToCartFormat(main['size']?.toString());
        final String temperature = _convertTemperatureToCartFormat(main['temperature']?.toString());

        // Construire les complémentaires
        final complementarySelections = _buildComplementariesForCart(details);

        // Générer l'ID du panier
        final cartItemId = _generateCartItemId(productId, size, temperature, complementarySelections);

        // Créer le CartItem
        final cartItem = CartItem(
          id: cartItemId,
          productId: productId,
          name: name,
          image: main['image']?.toString(),
          size: size,
          temperature: temperature,
          price: price,
          quantity: quantity,
          complementarySelections: complementarySelections,
        );

        // Ajouter au panier
        await CartService.addToCart(cartItem);
        itemsAdded += quantity;
      }

      if (!mounted) return;
      // Rediriger vers le panier après un court délai
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const CartPage()),
      );
    } catch (e) {
      if (!mounted) return;
      Fluttertoast.showToast(
        msg: "Erreur lors de l'ajout au panier",
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final cardColor = theme.cardColor;
    final borderColor = isDark ? Colors.grey.shade800 : const Color(0xFFEDEDED);
    final shadowColor = isDark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.06);
    final labelColor = isDark ? Colors.grey.shade400 : const Color(0xFF9E9E9E);
    final secondaryTextColor = isDark ? Colors.grey.shade500 : Colors.black54;
    final primaryGreen = theme.colorScheme.primary;
    final orange = Colors.orange;

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (!_isAuthenticated || orderData == null) {
      return Scaffold(
        body: Center(child: Text(_errorMessage ?? "Impossible de charger la commande")),
      );
    }

    final order = orderData!;

    // CORRECTION CRITIQUE : groupedProducts peut être Map ou List
    Map<String, dynamic> groupedProducts = {};
    final raw = order['groupedProducts'];

    if (raw is Map) {
      groupedProducts = Map<String, dynamic>.from(raw);
    } else if (raw is List) {
      // Cas rare : parfois l'API renvoie une liste → on ignore proprement
      groupedProducts = {};
    }

    final String realDate = _formatDate(order['createdAt']);
    final String realTotal = '${order['price'] ?? 0} QR';
    final String realStatus = order['status'] ?? widget.status;
    final String realPickup = order['type'] == 'CASH' ? 'In-store pickup' : 'Online payment';

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0.3,
        backgroundColor: theme.scaffoldBackgroundColor,
        leading: IconButton(
          icon: Image.asset('assets/Vector.png', height: 20, width: 20, color: theme.appBarTheme.foregroundColor),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text('Receipts', style: TextStyle(color: theme.appBarTheme.foregroundColor, fontSize: 18, fontWeight: FontWeight.w600)),
      ),
      bottomNavigationBar: realStatus == 'Completed'
          ? SafeArea(
        minimum: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: _reorder,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              elevation: 0,
            ),
            child: const Text('Reorder', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ),
      )
          : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: shadowColor, blurRadius: 8, offset: const Offset(0, 3))]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Image.asset('assets/cafe_icon.png', height: 20, color: primaryGreen),
                          const SizedBox(width: 8),
                          Text('Order ${order['id']}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: realStatus.contains('Progress') ? orange : primaryGreen, borderRadius: BorderRadius.circular(20)),
                        child: Text(realStatus, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(children: [Icon(Icons.calendar_today_outlined, size: 14, color: secondaryTextColor), const SizedBox(width: 6), Text(realDate, style: TextStyle(color: labelColor, fontSize: 13))]),
                  const SizedBox(height: 6),
                  Row(children: [Icon(Icons.location_on_outlined, size: 14, color: secondaryTextColor), const SizedBox(width: 6), Text(realPickup, style: TextStyle(color: labelColor, fontSize: 13))]),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ORDER ITEMS – AFFICHAGE DÉTAILLÉ
            _sectionContainer(
              context: context,
              title: "Order Items",
              children: groupedProducts.isEmpty
                  ? [const Text("Aucun produit", style: TextStyle(color: Colors.grey))]
                  : groupedProducts.entries.map<Widget>((entry) {
                final main = entry.value['main'] as Map<String, dynamic>;
                final details = (entry.value['details'] as List<dynamic>?) ?? [];

                final String name = main['name'] ?? 'Produit';
                final int basePrice = main['price'] ?? 0;
                final int qty = main['quantity'] ?? 1;
                final String size = main['size'] == 'S' ? 'Small' : main['size'] == 'M' ? 'Medium' : (main['size'] == 'L' ? 'Large' : main['size'] ?? '');
                final String temp = main['temperature'] == 'C' ? 'Cold' : main['temperature'] == 'S' ? 'Standard' : (main['temperature'] == 'H' ? 'Hot' : main['temperature'] ?? '');

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textColor)),
                    const SizedBox(height: 6),
                    Text("Base Price: $basePrice QR", style: TextStyle(fontSize: 14, color: secondaryTextColor)),
                    Text("Quantity: $qty", style: TextStyle(fontSize: 14, color: secondaryTextColor)),
                    if (size.isNotEmpty) Text("Size: $size", style: TextStyle(fontSize: 14, color: secondaryTextColor)),
                    if (temp.isNotEmpty) Text("Temperature: $temp", style: TextStyle(fontSize: 14, color: secondaryTextColor)),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text("Complementaries:", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textColor)),
                      ...details.map((d) {
                        final compName = d['name'] ?? 'Complement';
                        final compPrice = d['price'] ?? 0;
                        final compQty = d['quantity'] ?? 1;
                        return Padding(
                          padding: const EdgeInsets.only(left: 16, top: 4),
                          child: Text("• $compName${compPrice > 0 ? ' ${compPrice.toStringAsFixed(2)}' : ''} × $compQty QAR", style: TextStyle(fontSize: 13, color: secondaryTextColor)),
                        );
                      }).toList(),
                    ],
                    const Divider(height: 30),
                  ],
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // PRICE DETAILS
            _sectionContainer(
              context: context,
              title: "Price Details",
              children: [
                _priceRow("Total", realTotal, textColor: textColor, bold: true),
              ],
            ),
            const SizedBox(height: 20),

            // PAYMENT METHOD
            _sectionContainer(
              context: context,
              title: "Payment Method",
              children: [
                Row(
                  children: [
                    Icon(order['type'] == 'CASH' ? Icons.payments_outlined : Icons.credit_card, color: primaryGreen, size: 26),
                    const SizedBox(width: 10),
                    Text(order['type'] == 'CASH' ? 'Cash on pickup' : 'Online payment', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: textColor)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionContainer({required BuildContext context, required String title, required List<Widget> children}) {
    final theme = Theme.of(context);
    final cardColor = theme.cardColor;
    final shadowColor = theme.brightness == Brightness.dark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.06);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: shadowColor, blurRadius: 8, offset: const Offset(0, 3))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: theme.textTheme.bodyLarge?.color)),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _priceRow(String label, String value, {required Color textColor, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 15, color: textColor, fontWeight: bold ? FontWeight.w600 : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: 15, fontWeight: bold ? FontWeight.w600 : FontWeight.normal, color: textColor)),
        ],
      ),
    );
  }
}







