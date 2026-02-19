import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PaymentWebView extends StatefulWidget {
  final String url;
  final void Function(Map<String, dynamic> result) onPaymentCompleted;
  final void Function(Map<String, dynamic> result)? onPaymentFailed;

  const PaymentWebView({
    super.key,
    required this.url,
    required this.onPaymentCompleted,
    this.onPaymentFailed,
  });

  @override
  State<PaymentWebView> createState() => _PaymentWebViewState();
}

class _PaymentWebViewState extends State<PaymentWebView> {
  late final WebViewController _controller;
  final UniqueKey _webViewKey = UniqueKey();
  bool _hasReportedResult = false;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => _inspectForResult(),
          onWebResourceError: (error) {
            debugPrint("WEBVIEW ERROR: ${error.description}");
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Paiement"),
        backgroundColor: Colors.transparent,
      ),
      body: WebViewWidget(key: _webViewKey, controller: _controller),
    );
  }

  Future<void> _inspectForResult() async {
    if (_hasReportedResult) return;
    try {
      final rawBody = await _controller.runJavaScriptReturningResult(
        "document.body != null ? document.body.innerText : '';",
      );
      final bodyText = _sanitizeJsResult(rawBody);
      if (bodyText.isEmpty) return;
      final trimmed = bodyText.trim();
      if (!trimmed.startsWith('{') || !trimmed.endsWith('}')) return;

      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        if (decoded['success'] == true) {
          _hasReportedResult = true;
          if (mounted) {
            widget.onPaymentCompleted(decoded);
            Navigator.of(context).pop();
          }
        } else if (decoded['success'] == false && widget.onPaymentFailed != null) {
          _hasReportedResult = true;
          widget.onPaymentFailed!(decoded);
          if (mounted) {
            Navigator.of(context).pop();
          }
        }
      }
    } catch (e) {
      debugPrint("Failed to inspect payment result: $e");
    }
  }

  String _sanitizeJsResult(Object? raw) {
    if (raw == null) return '';
    var text = raw.toString();
    if (text.startsWith('"') && text.endsWith('"') && text.length >= 2) {
      text = text.substring(1, text.length - 1);
    }
    text = text.replaceAll(r'\"', '"').replaceAll(r'\n', '\n');
    return text;
  }
}
