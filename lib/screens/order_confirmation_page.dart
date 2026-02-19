import 'package:flutter/material.dart';
import 'package:neuf_metre_carre/screens/receipts_page.dart';
import 'package:provider/provider.dart';
import '../theme_provider.dart';
import 'home_screen.dart';
import 'receipts_page.dart';

class OrderConfirmationPage extends StatelessWidget {
  final String orderId;
  final String paymentMethod;
  final String estimatedTime;

  const OrderConfirmationPage({
    Key? key,
    required this.orderId,
    required this.paymentMethod,
    required this.estimatedTime,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyLarge?.color ?? (isDark ? Colors.white : Colors.black);
    final cardColor = theme.cardColor;
    final borderColor = isDark ? Colors.grey.shade800 : const Color(0xFFEAEAEA);
    final shadowColor = isDark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.03);
    final labelColor = isDark ? Colors.grey.shade400 : const Color(0xFF6B7280);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: SizedBox(
          height: 52,
          width: double.infinity,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
              elevation: 0,
            ),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const ReceiptsPage()),
                    (route) => false,
              );
            },
            child: Text(
              "Go to Receipt",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // === Cercle vert clair + vert + icône tasse + check ===
              Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Grand cercle vert clair
                  Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(isDark ? 0.15 : 0.11),
                      shape: BoxShape.circle,
                    ),
                  ),

                  // Petit cercle vert
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(isDark ? 0.2 : 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/cafe_icon.png',
                      width: 42,
                      height: 42,
                      color: theme.colorScheme.primary,
                    ),
                  ),

                  // Icône check en haut à droite
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 35,
                      height: 35,
                      child: Icon(
                        Icons.check_circle_outline_rounded,
                        color: theme.colorScheme.primary,
                        size: 34,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),

              // === Titre et texte ===
              Text(
                "Thank you for your order!",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: textColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                "Your coffee is being prepared. You'll receive a notification once it's ready.",
                style: TextStyle(
                  fontSize: 14,
                  color: textColor.withOpacity(0.6),
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),

              // === Carte infos commande ===
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: cardColor,
                  border: Border.all(color: borderColor, width: 1),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  children: [
                    _buildInfoRow(
                      "Order ID",
                      orderId,
                      labelColor: labelColor,
                      valueColor: textColor,
                    ),
                    const SizedBox(height: 30),
                    Divider(height: 24, thickness: 0.5, color: borderColor),
                    const SizedBox(height: 30),
                    _buildInfoRow(
                      "Estimated Time",
                      estimatedTime,
                      labelColor: labelColor,
                      valueColor: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 30),
                    Divider(height: 24, thickness: 0.5, color: borderColor),
                    const SizedBox(height: 30),
                    _buildInfoRow(
                      "Payment Method",
                      paymentMethod,
                      labelColor: labelColor,
                      valueColor: textColor,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  // === Widget pour les lignes d’info ===
  Widget _buildInfoRow(String label, String value, {required Color labelColor, required Color valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: labelColor,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}