import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../theme_provider.dart';
import '../services/auth_service.dart';
import 'home_screen.dart';
import 'cart_page.dart';
import 'favorites_page.dart';
import 'order_detail_page.dart';
import '../services/cart_service.dart';

class ReceiptsPage extends StatefulWidget {
  const ReceiptsPage({Key? key}) : super(key: key);
  @override
  State<ReceiptsPage> createState() => _ReceiptsPageState();
}

class _ReceiptsPageState extends State<ReceiptsPage> {
  int _selectedIndex = 3;
  bool cartHasItems = false;
  bool _hasToken = false;
  String? _accessToken;
  bool _isLoading = true;
  List<Map<String, dynamic>> orders = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkTokenAndLoadData();
    _refreshCartBadge();
  }

  Future<void> _checkTokenAndLoadData() async {
    final token = await AuthService.getAccessToken();
    if (!mounted) return;
    setState(() {
      _hasToken = token != null;
      _accessToken = token;
    });
    if (_hasToken) {
      await _fetchOrders();
    } else {
      setState(() {
        _isLoading = false;
      });
    }
    _refreshCartBadge();
  }

  Future<void> _fetchOrders() async {
    if (_accessToken == null) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final response = await http.get(
        Uri.parse('https://www.9m2.coffee/api/show-order'),
        headers: {
          'Authorization': 'Bearer $_accessToken',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 20));
      if (!mounted) return;
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          orders = data.cast<Map<String, dynamic>>();
          _isLoading = false;
        });
      } else if (response.statusCode == 401) {
        final refreshed = await AuthService.refreshToken();
        if (refreshed && mounted) {
          await _checkTokenAndLoadData();
        } else {
          setState(() {
            _hasToken = false;
            _isLoading = false;
          });
        }
      } else {
        setState(() {
          _errorMessage = 'Error ${response.statusCode}';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Connection failed';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _refreshCartBadge() async {
    final count = await CartService.getCartItemCount();
    if (!mounted) return;
    setState(() => cartHasItems = count > 0);
  }

  void _navigateToHome() {
    setState(() => _selectedIndex = 0);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  void _navigateToCart() {
    setState(() => _selectedIndex = 1);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CartPage()));
  }

  void _navigateToFavorite() {
    setState(() => _selectedIndex = 2);
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const FavoritesPage()));
  }

  void _navigateToReceipt() {
    setState(() => _selectedIndex = 3);
  }

  Color _statusBackground(String status) {
    final theme = Theme.of(context);
    if (status == 'Completed') return theme.colorScheme.primary;
    if (status.contains('Progress')) return Colors.orange;
    if (status == 'Canceled' || status == 'FAILED') return Colors.red.shade600;
    return Colors.grey.shade300;
  }

  Color _statusTextColor(String status) {
    if (status == 'Completed' || status.contains('Progress') || status == 'Canceled' || status == 'FAILED')
      return Colors.white;
    return Colors.black54;
  }

  // Fonction pour formater createdAt sans les secondes
  String _formatDateWithoutSeconds(String? dateTime) {
    if (dateTime == null || dateTime.isEmpty) return '';
    // Format reçu : "2025-11-20 14:43:55"
    final parts = dateTime.split(' ');
    if (parts.length != 2) return dateTime;
    final timePart = parts[1];
    final timeWithoutSeconds = timePart.substring(0, 5); // "14:43"
    return '${parts[0]} $timeWithoutSeconds'; // "2025-11-20 14:43"
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final cardColor = theme.cardColor;
    final borderColor = isDark ? Colors.grey.shade800 : const Color(0xFFEDEDED);
    final shadowColor = isDark ? Colors.black.withOpacity(0.3) : Colors.grey.withOpacity(0.08);

    if (!_hasToken) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          leading: IconButton(
            icon: Image.asset('assets/Vector.png', height: 20, width: 20, color: theme.appBarTheme.foregroundColor),
            onPressed: _navigateToHome,
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              const SizedBox(height: 0),
              Image.asset(
                isDark ? 'assets/no_receipts_dark.png' : 'assets/no_receipts_light.png',
                width: 500,
                height: 500,
                fit: BoxFit.contain,
              ),
            ],
          ),
        ),
        bottomNavigationBar: _buildBottomNavBar(),
      );
    }

    final bool isEmpty = orders.isEmpty;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0.3,
        leading: IconButton(
          icon: Image.asset('assets/Vector.png', height: 20, width: 20, color: theme.appBarTheme.foregroundColor),
          onPressed: _navigateToHome,
        ),
        title: isEmpty ? null : const Text("Receipts", style: TextStyle(fontWeight: FontWeight.w600, fontSize: 20)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      const SizedBox(height: 0),
                      Image.asset(
                        isDark ? 'assets/no_receipts_dark.png' : 'assets/no_receipts_light.png',
                        width: 500,
                        height: 500,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final String orderId = order['id']?.toString() ?? '#${index + 1000}';
                    final int itemCount = (order['list_products'] as List?)?.length ?? 0;
                    final String itemsText = itemCount == 1
                        ? '${order['list_products'][0]['mainProductName']}'
                        : '$itemCount items';
                    final String total = '${order['price'] ?? 0} QR';
                    final String status = order['fulfilmentStatus'] ?? 'Unknown';

                    // Formatage de la date sans les secondes
                    final String createdAt = _formatDateWithoutSeconds(order['createdAt']?.toString());

                    return GestureDetector(
                      onTap: () {
                        if (status.contains('Progress') || status == 'Completed') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => OrderDetailPage(
                                orderId: orderId,
                                date: 'Order date',
                                pickup: order['type'] == 'CASH' ? 'In-store pickup' : 'Online payment',
                                total: total,
                                paymentMethod: order['type'] == 'ONLINE' ? 'Credit card' : 'Cash',
                                status: status,
                              ),
                            ),
                          );
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                          boxShadow: [
                            BoxShadow(color: shadowColor, blurRadius: 6, offset: const Offset(0, 3)),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Image.asset('assets/cafe_icon.png', height: 16, color: theme.colorScheme.primary),
                                          const SizedBox(width: 6),
                                          Text("Order $orderId", style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: textColor)),
                                        ],
                                      ),
                                      // Affichage de la date sans les secondes
                                      Text(
                                        createdAt,
                                        style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.6)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(itemsText, style: TextStyle(fontSize: 14, color: textColor)),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(Icons.location_on_outlined, size: 16, color: Colors.grey.shade600),
                                      const SizedBox(width: 4),
                                      Text(
                                        order['type'] == 'CASH' ? 'In-store pickup' : 'Online payment',
                                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text("Total: $total", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: textColor)),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: _statusBackground(status),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              status == 'In Progress' ? 'In Progress' : status,
                                              style: TextStyle(color: _statusTextColor(status), fontWeight: FontWeight.w600, fontSize: 12),
                                            ),
                                          ),
                                          if (status.contains('Progress') || status == 'Completed')
                                            const Padding(
                                              padding: EdgeInsets.only(left: 12),
                                              child: Icon(CupertinoIcons.forward, size: 18, color: Colors.grey),
                                            ),
                                        ],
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
                  },
                ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildBottomNavBar() {
    return Container(
      height: 75,
      margin: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF212121), Color(0xFF616161)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.all(Radius.circular(40)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          GestureDetector(onTap: _navigateToHome, child: _BottomNavItem(iconPath: 'assets/home.png', label: "Home", selected: _selectedIndex == 0)),
          GestureDetector(
            onTap: _navigateToCart,
            child: _BottomNavItem(iconPath: 'assets/cart.png', label: "Cart", showBadge: cartHasItems, selected: _selectedIndex == 1),
          ),
          GestureDetector(onTap: _navigateToFavorite, child: _BottomNavItem(iconPath: 'assets/favorite.png', label: "Favorite", selected: _selectedIndex == 2)),
          GestureDetector(onTap: _navigateToReceipt, child: _BottomNavItem(iconPath: 'assets/receipt.png', label: "Receipt", selected: _selectedIndex == 3)),
        ],
      ),
    );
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
            Image.asset(iconPath, height: 24, color: selected ? selectedColor : unselectedColor),
            if (showBadge)
              const Positioned(top: 0, right: 0, child: Badge(backgroundColor: Colors.red, largeSize: 8)),
          ],
        ),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: selected ? selectedColor : unselectedColor, fontSize: 12)),
      ],
    );
  }
}