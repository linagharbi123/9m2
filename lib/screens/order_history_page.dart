import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/auth_service.dart';
import 'order_detail_page.dart';

class OrderHistoryPage extends StatefulWidget {
  const OrderHistoryPage({Key? key}) : super(key: key);

  @override
  State<OrderHistoryPage> createState() => _OrderHistoryPageState();
}

class _OrderHistoryPageState extends State<OrderHistoryPage> {
  bool isOngoingSelected = true;
  List<Map<String, dynamic>> ongoingOrders = [];
  List<Map<String, dynamic>> pastOrders = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<void> _fetchOrders({bool isRetry = false}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final token = await AuthService.getAccessToken();
    if (token == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = "Please login to view your orders";
      });
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('https://www.9m2.coffee/api/show-order'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final List<Map<String, dynamic>> orders = data.cast<Map<String, dynamic>>();

        final now = DateTime.now();
        final ongoing = <Map<String, dynamic>>[];
        final past = <Map<String, dynamic>>[];

        for (var order in orders) {
          final fulfilmentStatus = (order['fulfilmentStatus'] ?? '').toString().toLowerCase();
          final createdAtStr = order['createdAt'] as String?;
          final DateTime? createdAt = createdAtStr != null ? DateTime.tryParse(createdAtStr) : null;

          final products = (order['list_products'] as List<dynamic>?) ?? [];
          final firstProduct = products.isNotEmpty ? products.first as Map<String, dynamic> : null;

          final imageFileName = firstProduct?['mainProductImage'] as String?;
          final imageUrl = imageFileName != null && imageFileName.isNotEmpty
              ? 'https://www.9m2.coffee/get-public-image-server/$imageFileName'
              : null;

          final orderItem = {
            'id': order['id']?.toString() ?? '',
            'title': firstProduct?['mainProductName'] ?? 'Order #${order['id']}',
            'imageUrl': imageUrl,
            'price': '${order['price']} QR',
            'time': _formatDate(createdAt),
            'status': _getStatusText(fulfilmentStatus),
            'statusTextColor': _getStatusColor(fulfilmentStatus),
            'statusBgColor': _getStatusBgColor(fulfilmentStatus),
            'fulfilmentStatus': fulfilmentStatus,
            'type': order['type']?.toString() ?? 'CASH',
            'createdAt': createdAtStr,
          };

          if (fulfilmentStatus.contains('in progress') || fulfilmentStatus.contains('preparing')) {
            ongoing.add(orderItem);
          } else {
            past.add(orderItem);
          }
        }

        setState(() {
          ongoingOrders = ongoing;
          pastOrders = past;
          _isLoading = false;
        });
      } else if (response.statusCode == 401 && !isRetry) {
        // Token expiré → refresh automatique
        final refreshed = await AuthService.refreshToken();
        if (refreshed) {
          return _fetchOrders(isRetry: true);
        } else {
          setState(() {
            _isLoading = false;
            _errorMessage = "Session expired. Please login again.";
          });
        }
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = "Failed to load orders (${response.statusCode})";
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = "Network error. Please try again.";
      });
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Unknown date';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final orderDay = DateTime(date.year, date.month, date.day);

    if (orderDay == today) {
      return 'Today, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (orderDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else {
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
    }
  }

  String _getStatusText(String status) {
    if (status.contains('in progress') || status.contains('preparing')) return 'In Progress';
    if (status.contains('completed')) return 'Picked up';
    if (status.contains('cancelled')) return 'Cancelled';
    return 'Unknown';
  }

  Color _getStatusColor(String status) {
    if (status.contains('in progress') || status.contains('preparing')) return const Color(0xFF2563EB);
    if (status.contains('completed')) return const Color(0xFF15803D);
    if (status.contains('cancelled')) return Colors.red.shade600;
    return Colors.grey;
  }

  Color _getStatusBgColor(String status) {
    if (status.contains('in progress') || status.contains('preparing')) return const Color(0xFFDBEAFE);
    if (status.contains('completed')) return const Color(0xFFD1FAE5);
    if (status.contains('cancelled')) return Colors.red.shade50;
    return Colors.grey.shade200;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final cardColor = theme.cardColor;
    final borderColor = isDark ? Colors.grey.shade800 : Colors.grey.shade100;
    final shadowColor = isDark ? Colors.black.withOpacity(0.3) : Colors.grey.shade200;
    final tabBgColor = isDark ? Colors.grey.shade900 : const Color(0xFFF3F3F3);
    final primaryColor = theme.colorScheme.primary;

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
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: Text(
          'Order History',
          style: TextStyle(
            color: theme.appBarTheme.foregroundColor,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),

          // Onglets Ongoing / Past Orders
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Container(
              decoration: BoxDecoration(
                color: tabBgColor,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => isOngoingSelected = true),
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: isOngoingSelected ? primaryColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Ongoing',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isOngoingSelected ? Colors.white : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => isOngoingSelected = false),
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: !isOngoingSelected ? primaryColor : Colors.transparent,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Past Orders',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: !isOngoingSelected ? Colors.white : Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Contenu
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_errorMessage!, style: TextStyle(color: Colors.red.shade400)),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _fetchOrders, child: const Text("Retry")),
                ],
              ),
            )
                : (isOngoingSelected ? ongoingOrders : pastOrders).isEmpty
                ? Center(
              child: Text(
                isOngoingSelected ? "No ongoing orders" : "No past orders",
                style: TextStyle(color: textColor.withOpacity(0.6), fontSize: 16),
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: isOngoingSelected ? ongoingOrders.length : pastOrders.length,
              itemBuilder: (context, index) {
                final order = isOngoingSelected ? ongoingOrders[index] : pastOrders[index];
                return _buildOrderItem(
                  context: context,
                  orderId: order['id'] ?? '',
                  imageUrl: order['imageUrl'],
                  title: order['title'],
                  time: order['time'],
                  price: order['price'],
                  status: order['status'],
                  statusTextColor: order['statusTextColor'],
                  statusBackgroundColor: order['statusBgColor'],
                  cardColor: cardColor,
                  borderColor: borderColor,
                  shadowColor: shadowColor,
                  textColor: textColor,
                  fulfilmentStatus: order['fulfilmentStatus'] ?? '',
                  orderType: order['type'] ?? 'CASH',
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItem({
    required BuildContext context,
    required String orderId,
    required String? imageUrl,
    required String title,
    required String time,
    required String price,
    required String status,
    required Color statusTextColor,
    required Color statusBackgroundColor,
    required Color cardColor,
    required Color borderColor,
    required Color shadowColor,
    required Color textColor,
    required String fulfilmentStatus,
    required String orderType,
  }) {
    return GestureDetector(
      onTap: () {
        // Ouvrir la page de détails de commande
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OrderDetailPage(
              orderId: orderId,
              date: 'Order date',
              pickup: orderType == 'CASH' ? 'In-store pickup' : 'Online payment',
              total: price,
              paymentMethod: orderType == 'ONLINE' ? 'Credit card' : 'Cash',
              status: status,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: cardColor,
          border: Border.all(color: borderColor),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imageUrl != null
                  ? Image.network(
                imageUrl,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Image.asset('assets/iced_coffee.png', width: 60, height: 60, fit: BoxFit.cover),
              )
                  : Image.asset('assets/iced_coffee.png', width: 60, height: 60, fit: BoxFit.cover),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontWeight: FontWeight.w400, fontSize: 15, color: textColor),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: TextStyle(fontSize: 12, color: textColor.withOpacity(0.6)),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusBackgroundColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(fontSize: 11, color: statusTextColor, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            Text(
              price,
              style: TextStyle(fontWeight: FontWeight.w500, color: textColor),
            ),
          ],
        ),
      ),
    );
  }
}