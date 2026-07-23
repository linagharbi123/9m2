import 'package:flutter/material.dart';
import '../theme_provider.dart';

/// Privacy Policy - same content as https://9m2.coffee/privacy
/// Displayed in app style like Terms & Conditions and Help & Support
class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({Key? key}) : super(key: key);

  static const String _content = '''
Privacy Policy
Last updated: February 26, 2026

Introduction

At 9M² Coffee, we are committed to protecting your privacy and ensuring the security of your personal information. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you visit our locations or use our services.

By using our services, you agree to the collection and use of information in accordance with this policy.

Information We Collect

Personal Information
We collect personal information you voluntarily provide when you:
• Create an account in our app (name, email, password)
• Place an order through the app or at our locations
• Subscribe to newsletters
• Contact us with inquiries
• Participate in loyalty programs

Mobile Application Data
When you use our mobile app, we collect account info, profile photos (with your permission), device identifiers for push notifications, order history, and usage data to improve your experience.

Usage Information
We may automatically collect info such as IP address, device type, operating system, and app usage patterns.

How We Use Your Information

We use your information to:
• Process and fulfill orders
• Create and manage your account
• Send push notifications and app updates
• Send newsletters and promotional content (with consent)
• Respond to inquiries and provide support
• Improve products, services, and app experience
• Analyze usage patterns and optimize user experience
• Comply with legal obligations

Third-Party Services

We use third-party services such as Firebase, Google Sign-In, Apple Sign-In, and payment processors. They have their own privacy policies, and we encourage you to review them.

Camera & Photo Library Access

With your permission, we access your camera or photo library only to add or update your profile photo.

Push Notifications

We use your device identifier to send order updates, promotions, and app news. You can disable notifications in device settings.

Information Sharing

We do not sell or trade your personal info. We may share info with:
• Service providers (payment processors, cloud hosting)
• Legal authorities when required
• Business partners with explicit consent

Data Security

We use technical and organizational measures to protect your data but cannot guarantee absolute security.

Your Rights

• Access and copy your personal information
• Request corrections
• Request deletion
• Opt-out of marketing communications
• Withdraw consent at any time

Cookies & Tracking

We use cookies on our website for a better experience. Mobile app does not use cookies.

Children's Privacy

Our services are not directed at children under 18. We do not knowingly collect information from them.

Changes to This Policy

We may update this policy and notify users by posting the new version or via the app/email.

Contact Us

Email: info@9m2coffee.com

Locations: Place Vendome Mall (Doha, Qatar) & Dubai Industrial City (Dubai, UAE)
''';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: theme.appBarTheme.foregroundColor,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Privacy Policy",
          style: TextStyle(
            color: theme.appBarTheme.foregroundColor,
            fontWeight: FontWeight.w600,
            fontSize: 17,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Text(
          _content.trim(),
          style: TextStyle(
            fontSize: 15,
            color: textColor,
            height: 1.6,
          ),
        ),
      ),
    );
  }
}