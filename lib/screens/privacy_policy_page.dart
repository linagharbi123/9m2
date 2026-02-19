import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme_provider.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = theme.textTheme.bodyMedium?.color ?? Colors.black87;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Image.asset(
            'assets/Vector.png',
            height: 20,
            width: 20,
            color: theme.appBarTheme.foregroundColor,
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
          "Your privacy is important to us. This Privacy Policy explains how our coffee shop app collects, uses, and protects your personal information.\n\n"
              "We collect data such as your name, contact details, and order history to improve our services and provide a better experience.\n\n"
              "We do not share your information with third parties, except when required by law or to process your orders securely.\n\n"
              "You can request to delete your account and data anytime by contacting our support team.\n\n"
              "By using our app, you agree to this Privacy Policy and consent to our data practices.",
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