import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme_provider.dart';

class TermsConditionsPage extends StatelessWidget {
  const TermsConditionsPage({Key? key}) : super(key: key);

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
          "Terms & Conditions",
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
          "By using our coffee shop app, you agree to these Terms and Conditions.\n\n"
              "Orders placed through the app are subject to availability and confirmation. Prices may change without prior notice.\n\n"
              "Users are responsible for providing accurate information when placing orders.\n\n"
              "Any misuse of the app, including fraudulent activity or unauthorized access, will result in account suspension.\n\n"
              "Our app reserves the right to modify these terms at any time, with updates reflected in this section.\n\n"
              "Thank you for being part of our coffee community!",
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