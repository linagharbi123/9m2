import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme_provider.dart';
import 'order_confirmation_page.dart';
import 'home_screen.dart';
import 'favorites_page.dart';
import 'receipts_page.dart';
import 'payment_webview.dart';
import 'register_screen.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../services/cart_service.dart';
import '../services/auth_service.dart';


const Color _grey900 = Color(0xFF212121); // Colors.grey.shade900
const Color _grey700 = Color(0xFF616161);

// Widget réutilisable pour les items de la bottom bar (exactement comme dans FavoritesPage)
class _BottomNavItem extends StatelessWidget {
  final String iconPath;
  final String label;
  final bool selected;
  final bool showBadge;

  const _BottomNavItem({
    required this.iconPath,
    required this.label,
    this.selected = false,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedColor = theme.colorScheme.primary;
    final unselectedColor = Colors.white;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          children: [
            Image.asset(
              iconPath,
              height: 24,
              color: selected ? selectedColor : unselectedColor,
            ),
            if (showBadge)
              const Positioned(
                top: 0,
                right: 0,
                child: Badge(
                  backgroundColor: Colors.red,
                  largeSize: 8,
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: selected ? selectedColor : unselectedColor,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class CartPage extends StatefulWidget {
  const CartPage({Key? key}) : super(key: key);

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  List<CartItem> _cartItems = [];
  bool _isLoading = true;

  // Variables de paiement
  bool _isProcessingPayment = false;
  bool _isPaymentDone = false;
  bool _isPaymentError = false;

  // Token
  bool _hasToken = false;
  String? _accessToken;
  int? _pendingOrderId;

  final String _baseUrl = "https://www.9m2.coffee";

  // Pour la bottom bar
  int _selectedIndex = 1;
  bool cartHasItems = false;

  @override
  void initState() {
    super.initState();
    _checkTokenAndLoadCart();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkTokenAndLoadCart();
  }

  Future<void> _checkTokenAndLoadCart() async {
    final token = await AuthService.getAccessToken();
    setState(() {
      _hasToken = token != null;
      _accessToken = token;
    });
    _loadCartItems();
  }

  Future<void> _loadCartItems() async {
    final items = await CartService.getCartItems();
    if (!mounted) return;
    setState(() {
      _cartItems = items;
      _isLoading = false;
      cartHasItems = items.isNotEmpty;
    });
    _printCartContent(items);
  }

  void _printCartContent(List<CartItem> items) {
    print("════════════════════════════════════════════════");
    print(" CONTENU DU PANIER (SharedPreferences)");
    print("════════════════════════════════════════════════");
    if (items.isEmpty) {
      print("Panier vide !");
    } else {
      for (int i = 0; i < items.length; i++) {
        final item = items[i];
        print("Item ${i + 1}/${items.length}:");
        print(" → ID unique : ${item.id}");
        print(" → Nom : ${item.name}");
        print(" → Produit ID : ${item.productId}");
        print(" → Image : ${item.image}");
        print(" → Taille : ${item.size}");
        print(" → Température : ${item.temperature}");
        print(" → Prix unitaire : ${item.price} QR");
        print(" → Quantité : ${item.quantity}");
        print(" → Total ligne : ${(item.price * item.quantity).toStringAsFixed(2)} QR");
        print(" → Compléments : ${item.complementarySelections}");
        print(" ──────────────────────────────────────────────");
      }
      final totalItems = items.fold(0, (sum, item) => sum + item.quantity);
      final totalPrice = items.fold(0.0, (sum, item) => sum + (item.price * item.quantity));
      print("RÉSUMÉ PANIER :");
      print(" Articles total : $totalItems");
      print(" Montant total : ${totalPrice.toStringAsFixed(2)} QR");
    }
    print("════════════════════════════════════════════════\n");
  }

  void _navigateToHome() {
    setState(() => _selectedIndex = 0);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  void _navigateToCart() {
    setState(() => _selectedIndex = 1);
    // Déjà sur CartPage → rien à faire
  }

  void _navigateToFavorites() {
    setState(() => _selectedIndex = 2);
    // Tu devras créer cette page plus tard si elle n'existe pas encore
     Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const FavoritesPage()));
  }

  void _navigateToReceipt() {
    setState(() => _selectedIndex = 3);
     Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ReceiptsPage()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final Color backgroundColor = theme.scaffoldBackgroundColor;
    final Color textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final Color cardColor = theme.cardColor;
    final Color borderColor = isDark ? Colors.grey.shade800 : const Color(0xFFEAEAEA);
    final Color popupBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final Color popupShadow = isDark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.08);

    final bool isCartEmpty = !_isLoading && _cartItems.isEmpty;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          backgroundColor: backgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: Image.asset('assets/Vector.png', height: 20, width: 20, color: textColor),
            onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen())),
          ),
          centerTitle: true,
          title: Text("Cart", style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Stack(
      children: [
        Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: backgroundColor,
            elevation: 0,
            leading: IconButton(
              icon: Image.asset('assets/Vector.png', height: 20, width: 20, color: textColor),
              onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen())),
            ),
            centerTitle: true,
            title: isCartEmpty
                ? null
                : Text("Cart", style: TextStyle(color: textColor, fontWeight: FontWeight.w600)),
          ),
          body: isCartEmpty
              ? Column(
            children: [
              const SizedBox(height: 0),
              Center(
                child: Image.asset(
                  isDark ? 'assets/no_product_dark.png' : 'assets/no_product_light.png',
                  width: 500,
                  height: 500,
                  fit: BoxFit.contain,
                ),
              ),
              const Spacer(),
            ],
          )
              : Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    children: _cartItems
                        .map((item) => _buildCartItemFromData(
                      item: item,
                      textColor: textColor,
                      borderColor: borderColor,
                      cardColor: cardColor,
                    ))
                        .toList(),
                  ),
                ),
              ),
              _buildBottomBar(
                _cartItems.fold(0.0, (sum, item) => sum + (item.price * item.quantity)),
              ),
            ],
          ),

          // Bottom Navigation Bar → visible SEULEMENT quand le panier est vide
          bottomNavigationBar: isCartEmpty
              ? Container(
            height: 75,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_grey900, _grey700],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(40),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                GestureDetector(
                  onTap: _navigateToHome,
                  child: _BottomNavItem(
                    iconPath: 'assets/home.png',
                    label: "Home",
                    selected: _selectedIndex == 0,
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _selectedIndex = 1),
                  child: _BottomNavItem(
                    iconPath: 'assets/cart.png',
                    label: "Cart",
                    showBadge: cartHasItems,
                    selected: _selectedIndex == 1,
                  ),
                ),
                GestureDetector(
                  onTap: _navigateToFavorites,
                  child: _BottomNavItem(
                    iconPath: 'assets/favorite.png',
                    label: "Favorite",
                    selected: _selectedIndex == 2,
                  ),
                ),
                GestureDetector(
                  onTap: _navigateToReceipt,
                  child: _BottomNavItem(
                    iconPath: 'assets/receipt.png',
                    label: "Receipt",
                    selected: _selectedIndex == 3,
                  ),
                ),
              ],
            ),
          )
              : null,
        ),

        // Popups de paiement
        if (_isProcessingPayment || _isPaymentDone || _isPaymentError)
          Container(
            color: backgroundColor.withOpacity(0.7),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                child: _isPaymentError
                    ? _buildErrorPopup(popupBg: popupBg, popupShadow: popupShadow, textColor: textColor)
                    : _isPaymentDone
                    ? _buildDonePopup(popupBg: popupBg, popupShadow: popupShadow, textColor: textColor)
                    : _buildLoadingPopup(popupBg: popupBg, popupShadow: popupShadow, textColor: textColor),
              ),
            ),
          ),
      ],
    );
  }

  // ====================== TOUTES LES FONCTIONS RESTENT IDENTIQUES ======================

  Future<void> _handlePayment() async {
    if (_accessToken == null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen()));
      return;
    }

    setState(() {
      _isProcessingPayment = true;
      _isPaymentError = false;
      _isPaymentDone = false;
    });

    try {
      final int orderId = await _getOrCreateOrderId();
      final paymentResponse = await _getPaymentUrl(orderId);
      if (paymentResponse == null || paymentResponse['success'] != true) {
        throw Exception("Impossible d'obtenir l'URL de paiement");
      }

      final String paymentUrl = paymentResponse['payment_url'];
      setState(() {
        _isProcessingPayment = false;
        _isPaymentDone = false;
      });

      final uri = Uri.tryParse(paymentUrl);
      if (uri == null) throw Exception("URL de paiement invalide");

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentWebView(
            url: paymentUrl,
            onPaymentCompleted: (result) => _onWebViewPaymentCompleted(result, orderId.toString()),
            onPaymentFailed: (result) => _onWebViewPaymentFailed(result),
          ),
        ),
      );
    } catch (e) {
      print("Erreur paiement : $e");
      setState(() {
        _isProcessingPayment = false;
        _isPaymentError = true;
      });
    }
  }

  Future<void> _onWebViewPaymentCompleted(Map<String, dynamic> result, String fallbackOrderId) async {
    final orderId = (result['order_id'] ?? fallbackOrderId).toString();
    final paymentMethod = (result['payment_type'] ?? 'CARD').toString().toUpperCase();

    if (!mounted) return;
    setState(() {
      _isProcessingPayment = false;
      _isPaymentError = false;
      _isPaymentDone = true;
      _pendingOrderId = null;
    });

    await CartService.clearCart();
    await _loadCartItems();

    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        _isPaymentDone = false;
      });
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderConfirmationPage(
            orderId: orderId,
            paymentMethod: paymentMethod,
            estimatedTime: "15 min",
          ),
        ),
      );
    });
  }

  void _onWebViewPaymentFailed(Map<String, dynamic> result) {
    final orderIdValue = result['order_id'];
    final parsedOrderId = int.tryParse(orderIdValue?.toString() ?? '');
    if (parsedOrderId != null) {
      _pendingOrderId = parsedOrderId;
    }
    if (!mounted) return;
    setState(() {
      _isProcessingPayment = false;
      _isPaymentDone = false;
      _isPaymentError = true;
    });
  }

  Future<int> _getOrCreateOrderId() async {
    if (_pendingOrderId != null) return _pendingOrderId!;

    final orderResponse = await _createOrder();
    if (orderResponse == null || orderResponse['success'] != true) {
      throw Exception(orderResponse?['message'] ?? "Erreur création commande");
    }

    final int orderId = orderResponse['data']['id'];
    setState(() {
      _pendingOrderId = orderId;
    });
    return orderId;
  }

  Future<Map<String, dynamic>?> _createOrder() async {
    final uri = Uri.parse("$_baseUrl/api/create-order");
    var request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $_accessToken';
    request.headers['Accept'] = 'application/json';
    request.fields['name'] = '';
    request.fields['phone'] = '';
    request.fields['address'] = '';

    for (int i = 0; i < _cartItems.length; i++) {
      final item = _cartItems[i];
      request.fields['productId[$i]'] = item.productId.toString();
      request.fields['selectedQuantity[$i]'] = item.quantity.toString();
      request.fields['selectedSize[$i]'] = item.size ?? '';
      request.fields['selectedTemperature[$i]'] = (item.temperature ?? '').toLowerCase() == 'none' ? '' : (item.temperature ?? '');

      if (item.complementarySelections.isNotEmpty) {
        int complementIndex = 0;
        item.complementarySelections.forEach((_, complementsList) {
          for (final comp in complementsList) {
            final compId = comp['id'];
            final qty = (comp['quantity'] ?? 1).toString();
            if (compId != null) {
              request.fields['selectedComplementaries[$i][productComplementaryId][$complementIndex]'] = compId.toString();
              request.fields['selectedComplementaries[$i][quantity][$complementIndex]'] = qty;
              complementIndex++;
            }
          }
        });
      } else {
        request.fields['selectedComplementaries[$i]'] = '';
      }
    }

    try {
      final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final jsonResponse = json.decode(response.body);
        print("Commande créée avec succès : $jsonResponse");
        return jsonResponse;
      } else {
        print("Erreur create-order ${response.statusCode}: ${response.body}");
        return null;
      }
    } catch (e) {
      print("Exception lors de create-order : $e");
      return null;
    }
  }

  Future<Map<String, dynamic>?> _getPaymentUrl(int orderId) async {
    final url = "$_baseUrl/api/payment/checkout/$orderId";
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: json.encode({}),
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        print("Erreur checkout ${response.statusCode}: ${response.body}");
        return null;
      }
    } catch (e) {
      print("Exception lors du checkout : $e");
      return null;
    }
  }

  void _retryPayment() {
    setState(() => _isPaymentError = false);
    _handlePayment();
  }

  Widget _buildLoadingPopup({required Color popupBg, required Color popupShadow, required Color textColor}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          key: const ValueKey("loading"),
          width: 270,
          height: 110,
          padding: const EdgeInsets.only(top: 36, bottom: 24, left: 24, right: 24),
          decoration: BoxDecoration(
            color: popupBg,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: popupShadow, blurRadius: 15, spreadRadius: 2)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Payment is in progress",
                style: TextStyle(
                  inherit: false,
                  fontWeight: FontWeight.w600,
                  fontSize: 15.5,
                  color: textColor,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                "Votre paiement est en cours",
                style: TextStyle(
                  inherit: false,
                  fontSize: 13,
                  color: textColor.withOpacity(0.7),
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: -28,
          left: 0,
          right: 0,
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(width: 54, height: 54, decoration: BoxDecoration(color: popupBg, shape: BoxShape.circle)),
                const SizedBox(width: 35, height: 35, child: CircularProgressIndicator(strokeWidth: 3, valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF2196F3)))),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDonePopup({required Color popupBg, required Color popupShadow, required Color textColor}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          key: const ValueKey("done"),
          width: 270,
          height: 110,
          padding: const EdgeInsets.only(top: 36, bottom: 24, left: 24, right: 24),
          decoration: BoxDecoration(color: popupBg, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: popupShadow, blurRadius: 15, spreadRadius: 2)]),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Done!",
                style: TextStyle(
                  inherit: false,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: textColor,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                "Enjoy your order",
                style: TextStyle(
                  inherit: false,
                  fontSize: 13,
                  color: textColor.withOpacity(0.7),
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: -28,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(color: popupBg, shape: BoxShape.circle),
              child: const Icon(Icons.check_circle, color: Color(0xFF2196F3), size: 38),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorPopup({required Color popupBg, required Color popupShadow, required Color textColor}) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          key: const ValueKey("error"),
          width: 270,
          height: 170,
          padding: const EdgeInsets.only(top: 40, bottom: 24, left: 24, right: 24),
          decoration: BoxDecoration(color: popupBg, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: popupShadow, blurRadius: 15, spreadRadius: 2)]),
          child: Column(
            children: [
              Text(
                "We couldn't proceed\nyour payment",
                style: TextStyle(
                  inherit: false,
                  fontWeight: FontWeight.w700,
                  fontSize: 15.5,
                  color: textColor,
                  decoration: TextDecoration.none,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                "Please try again",
                style: TextStyle(
                  inherit: false,
                  fontSize: 13,
                  color: textColor.withOpacity(0.7),
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _retryPayment,
                child: Container(
                  height: 30,
                  width: 150,
                  decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Colors.grey.shade700 : Colors.black, borderRadius: BorderRadius.circular(8)),
                  alignment: Alignment.center,
                  child: const Text(
                      "Try Again",
                      style: TextStyle(
                          inherit: false,
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500

                      )
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: -28,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(color: popupBg, shape: BoxShape.circle),
              child: const Icon(Icons.error_outline, color: Colors.red, size: 38),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCartItemFromData({required CartItem item, required Color textColor, required Color borderColor, required Color cardColor}) {
    final imagePath = item.image;
    final imageWidget = imagePath != null && imagePath.isNotEmpty
        ? Image.network('https://www.9m2.coffee/get-public-image-server/$imagePath', height: 70, width: 80, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Image.asset('assets/iced.png', height: 70, width: 80, fit: BoxFit.contain))
        : Image.asset('assets/iced.png', height: 70, width: 80, fit: BoxFit.contain);

    final List<String> complementNames = [];
    item.complementarySelections.forEach((_, list) {
      for (var comp in list) {
        final name = comp['name']?.toString();
        if (name != null && name.isNotEmpty) complementNames.add(name);
      }
    });

    final double lineTotal = item.price * item.quantity;

    return _buildCartItem(
      imageWidget: imageWidget,
      title: item.name,
      temperature: item.temperature,
      size: item.size,
      complementNames: complementNames,
      lineTotal: lineTotal,
      quantity: item.quantity,
      onAdd: () async { await CartService.updateQuantity(item.id, item.quantity + 1); _loadCartItems(); },
      onRemove: item.quantity > 1 ? () async { await CartService.updateQuantity(item.id, item.quantity - 1); _loadCartItems(); } : null,
      onDelete: () async { await CartService.removeFromCart(item.id); _loadCartItems(); },
      textColor: textColor,
      borderColor: borderColor,
      cardColor: cardColor,
    );
  }

  Widget _buildCartItem({
    required Widget imageWidget,
    required String title,
    required String? temperature,
    required String size,
    required List<String> complementNames,
    required double lineTotal,
    required int quantity,
    required VoidCallback onAdd,
    required VoidCallback? onRemove,
    required VoidCallback onDelete,
    required Color textColor,
    required Color borderColor,
    required Color cardColor,
  }) {
    final Color greyColor = textColor.withOpacity(0.6);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: cardColor, border: Border.all(color: borderColor)),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(borderRadius: BorderRadius.circular(8), child: imageWidget),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textColor)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.local_cafe_outlined, size: 14, color: greyColor), const SizedBox(width: 4), Text(size, style: TextStyle(fontSize: 13, color: greyColor))]),
                        if (temperature != null && temperature.isNotEmpty && temperature.toLowerCase() != 'none')
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(temperature.toLowerCase().contains('hot') || temperature.toLowerCase().contains('chaud') ? Icons.local_fire_department : Icons.ac_unit, size: 14, color: temperature.toLowerCase().contains('hot') || temperature.toLowerCase().contains('chaud') ? Colors.orange : Colors.blue),
                              const SizedBox(width: 4),
                              Text(temperature, style: TextStyle(fontSize: 13, color: greyColor)),
                            ],
                          ),
                      ],
                    ),
                    if (complementNames.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.add_circle_outline, size: 14, color: Colors.grey.shade600),
                          const SizedBox(width: 6),
                          Expanded(child: Text(complementNames.join(' • '), style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600, height: 1.3))),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text("${lineTotal.toStringAsFixed(2)} QR", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor)),
                  ],
                ),
              ),
            ],
          ),
          Positioned(top: 0, right: 0, child: GestureDetector(onTap: onDelete, child: Image.asset('assets/delete.png', height: 26, width: 26, color: Colors.red))),
          Positioned(
            bottom: 0,
            right: 0,
            child: Row(
              children: [
                GestureDetector(
                  onTap: onRemove,
                  child: Container(
                    height: 26,
                    width: 26,
                    decoration: BoxDecoration(color: quantity == 1 ? const Color(0xFFB8D94B).withOpacity(0.3) : const Color(0xFFB8D94B), borderRadius: BorderRadius.circular(6)),
                    alignment: Alignment.center,
                    child: const Icon(Icons.remove, size: 18, color: Colors.black),
                  ),
                ),
                const SizedBox(width: 6),
                Text('$quantity', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: onAdd,
                  child: Container(height: 26, width: 26, decoration: BoxDecoration(color: const Color(0xFFB8D94B), borderRadius: BorderRadius.circular(6)), alignment: Alignment.center, child: const Icon(Icons.add, size: 18, color: Colors.black)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(double total) {
    final totalText = total % 1 == 0 ? total.toInt().toString() : total.toStringAsFixed(2);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(color: Colors.black, borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24))),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [const Text("Total", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)), const Spacer(), Text("$totalText QR", style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))]),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _handlePayment,
              child: Container(
                height: 50,
                width: double.infinity,
                decoration: BoxDecoration(color: const Color(0xFFB8D435), borderRadius: BorderRadius.circular(25)),
                alignment: Alignment.center,
                child: const Text("Pay", style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}