import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../theme_provider.dart';
import 'cart_page.dart';
import 'home_screen.dart';
import 'receipts_page.dart';
import 'product_detail_screen.dart';
import '../services/favorite_service.dart';
import '../services/cart_service.dart';
import '../services/cache_service.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({Key? key}) : super(key: key);

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  int _selectedIndex = 2;
  bool cartHasItems = false;

  List<FavoriteProduct> favoriteItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchFavorites();
    _refreshCartBadge();
  }

  Future<void> _fetchFavorites() async {
    final items = await FavoriteService.getFavorites();
    final filtered = await _filterExistingFavorites(items);
    if (!mounted) return;
    setState(() {
      favoriteItems = filtered;
      _isLoading = false;
    });
  }

  Future<List<FavoriteProduct>> _filterExistingFavorites(List<FavoriteProduct> items) async {
    final List<FavoriteProduct> valid = [];
    for (final item in items) {
      final exists = await _productExists(item.id);
      if (exists) {
        valid.add(item);
      } else {
        await FavoriteService.removeFavorite(item.id);
      }
    }
    return valid;
  }

  Future<bool> _productExists(int productId) async {
    // Vérifier d'abord dans le cache
    final cachedProduct = await CacheService.getProduct(productId);
    if (cachedProduct != null) {
      return true;
    }

    // Vérifier via l'API si pas dans le cache
    try {
      final response = await http.get(
        Uri.parse('https://www.9m2.coffee/get-product/$productId'),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data == null) return false;
        
        Map<String, dynamic>? productData;
        if (data is List) {
          if (data.isEmpty) return false;
          productData = data[0] as Map<String, dynamic>;
        } else if (data is Map<String, dynamic>) {
          productData = data;
        } else {
          return false;
        }

        // Sauvegarder dans le cache pour la prochaine fois
        if (productData != null) {
          await CacheService.setProduct(productId, productData);
          return true;
        }
        return false;
      }
      if (response.statusCode == 404) return false;
    } catch (_) {
      return true; // En cas d'erreur, on suppose que le produit existe pour éviter de le supprimer
    }
    return false;
  }

  Future<void> _refreshCartBadge() async {
    final count = await CartService.getCartItemCount();
    if (!mounted) return;
    setState(() => cartHasItems = count > 0);
  }

  void _navigateToHome() {
    setState(() => _selectedIndex = 0);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
  }

  void _navigateToCart() {
    setState(() => _selectedIndex = 1);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const CartPage()),
    );
  }

  void _navigateToReceipt() {
    setState(() => _selectedIndex = 3);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const ReceiptsPage()),
    );
  }

  void _navigateToProductDetails(int productId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(productId: productId),
      ),
    ).then((_) {
      _refreshCartBadge();
      _fetchFavorites();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final cardColor = theme.cardColor;
    final shadowColor = isDark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.05);
    final bool isEmpty = !_isLoading && favoriteItems.isEmpty;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Image.asset(
            'assets/Vector.png',
            height: 20,
            width: 20,
            color: theme.appBarTheme.foregroundColor,
          ),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          ),
        ),
        title: isEmpty
            ? null
            : Text(
          'Favorites',
          style: TextStyle(
            color: theme.appBarTheme.foregroundColor,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),

      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : isEmpty
          ? Center(
        child: Column(
          children: [
            Image.asset(
              isDark ? 'assets/no_favorites_dark.png' : 'assets/no_favorites_light.png',
              width: 500,
              height: 500,
              fit: BoxFit.contain,
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _fetchFavorites,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: _buildDynamicLayout(
              context,
              cardColor,
              textColor,
              shadowColor,
              theme,
            ),
          ),
        ),
      ),

      bottomNavigationBar: Container(
        height: 75,
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.grey.shade900, Colors.grey.shade700],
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
              onTap: _navigateToCart,
              child: _BottomNavItem(
                iconPath: 'assets/cart.png',
                label: "Cart",
                showBadge: cartHasItems,
                selected: _selectedIndex == 1,
              ),
            ),
            GestureDetector(
              onTap: () => setState(() => _selectedIndex = 2),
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
      ),
    );
  }

  Widget _buildDynamicLayout(
      BuildContext context,
      Color cardColor,
      Color textColor,
      Color shadowColor,
      ThemeData theme,
      ) {
    List<Widget> rows = [];

    List<List<FavoriteProduct>> groups = [];
    for (int i = 0; i < favoriteItems.length; i += 2) {
      int end = (i + 2 <= favoriteItems.length) ? i + 2 : favoriteItems.length;
      groups.add(favoriteItems.sublist(i, end));
    }

    for (int i = 0; i < groups.length; i++) {
      List<FavoriteProduct> g = groups[i];

      if (g.length == 1 && i == groups.length - 1) {
        rows.add(
          _buildLargeFavoriteCard(g.first, cardColor, textColor, shadowColor, theme),
        );
      } else {
        rows.add(
          Row(
            children: [
              Expanded(
                child: _buildReorderStyleAddItem(
                    g[0], cardColor, textColor, shadowColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildReorderStyleAddItem(
                    g.length > 1 ? g[1] : g[0], cardColor, textColor, shadowColor),
              ),
            ],
          ),
        );
      }

      rows.add(const SizedBox(height: 18));
    }

    return Column(children: rows);
  }

  Widget _buildScrollableProductName(String name, TextStyle style) {
    return SizedBox(
      height: 40,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Text(
          name,
          style: style,
          softWrap: false,
        ),
      ),
    );
  }

  // MODIFIÉ : Le bouton "+" ouvre maintenant les détails du produit
  Widget _buildReorderStyleAddItem(
      FavoriteProduct product, Color cardColor, Color textColor, Color shadowColor) {
    return GestureDetector(
      onTap: () => _navigateToProductDetails(product.id),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              'assets/Heart.png',
              width: 20,
              height: 20,
              color: Colors.red,
            ),
            const SizedBox(height: 8),

            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: _buildProductImage(
                  product.image,
                  width: 90,
                  height: 90,
                  fit: BoxFit.cover,
                ),
              ),
            ),

            const SizedBox(height: 10),

            _buildScrollableProductName(
              product.name,
              TextStyle(
                color: textColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 4),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_formatPrice(product.price)} QR',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                  ),
                ),
                GestureDetector(
                  // ICI : on ouvre les détails du produit
                  onTap: () => _navigateToProductDetails(product.id),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add, size: 16, color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // MODIFIÉ AUSSI : le bouton "Add to cart" de la grande carte ouvre les détails
  Widget _buildLargeFavoriteCard(FavoriteProduct product, Color cardColor, Color textColor,
      Color shadowColor, ThemeData theme) {
    return GestureDetector(
      onTap: () => _navigateToProductDetails(product.id),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Image.asset(
                'assets/Heart.png',
                width: 20,
                height: 20,
                color: Colors.red,
              ),
            ),
            const SizedBox(width: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _buildProductImage(product.image, width: 80, height: 100, fit: BoxFit.cover),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildScrollableProductName(
                    product.name,
                    TextStyle(
                      color: textColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 36),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_formatPrice(product.price)} QR',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 14,
                        ),
                      ),
                      ElevatedButton(
                        // ICI : on ouvre les détails du produit au lieu d'ajouter au panier
                        onPressed: () => _navigateToProductDetails(product.id),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          minimumSize: const Size(110, 36),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text("Add to cart", style: TextStyle(fontSize: 13)),
                            SizedBox(width: 5),
                            Icon(Icons.add, size: 16),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(String? imagePath,
      {double width = 80, double height = 80, BoxFit fit = BoxFit.cover}) {
    if (imagePath != null && imagePath.isNotEmpty) {
      return Image.network(
        'https://www.9m2.coffee/get-public-image-server/$imagePath',
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) =>
            Image.asset('assets/iced_coffee.png', width: width, height: height, fit: fit),
      );
    }
    return Image.asset('assets/iced_coffee.png', width: width, height: height, fit: fit);
  }

  String _formatPrice(double price) {
    if (price == 0) return '--';
    return price % 1 == 0 ? price.toInt().toString() : price.toStringAsFixed(2);
  }
}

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