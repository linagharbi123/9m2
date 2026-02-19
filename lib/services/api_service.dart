// lib/services/api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../global.dart' as globals;
import 'auth_service.dart';
import 'package:flutter/material.dart';

class ApiService {
  static const String baseUrl = 'https://www.9m2.coffee/api';

  static Future<http.Response> request(
      BuildContext? context,
      String endpoint, {
        String method = 'GET',
        Map<String, dynamic>? body,
      }) async {
    final url = Uri.parse('$baseUrl/$endpoint');
    Map<String, String> headers = {
      'Authorization': 'Bearer ${globals.accessToken ?? ''}',
      'Content-Type': 'application/json',
    };

    http.Response response;

    if (method == 'POST') {
      response = await http.post(url, headers: headers, body: jsonEncode(body));
    } else if (method == 'PUT') {
      response = await http.put(url, headers: headers, body: jsonEncode(body));
    } else {
      response = await http.get(url, headers: headers);
    }

    if (response.statusCode == 401) {
      print('🔒 Token expiré, tentative de refresh...');
      bool refreshed = await AuthService.refreshToken();

      if (refreshed) {
        headers['Authorization'] = 'Bearer ${globals.accessToken ?? ''}';
        if (method == 'POST') {
          response = await http.post(url, headers: headers, body: jsonEncode(body));
        } else if (method == 'PUT') {
          response = await http.put(url, headers: headers, body: jsonEncode(body));
        } else {
          response = await http.get(url, headers: headers);
        }
      } else {
        print('❌ Refresh échoué — retour à la page de login');
        await AuthService.clearTokens();
        if (context != null) {
          Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
        }
      }
    }

    return response;
  }

  static Future<http.Response> requestFormData(
      BuildContext? context,
      String endpoint, {
        Map<String, String>? fields,
        String method = 'POST',
      }) async {
    Future<http.Response> send() async {
      final url = Uri.parse('$baseUrl/$endpoint');
      final request = http.MultipartRequest(method, url);
      request.headers['Authorization'] = 'Bearer ${globals.accessToken ?? ''}';
      (fields ?? {}).forEach((key, value) => request.fields[key] = value);
      final streamed = await request.send();
      return http.Response.fromStream(streamed);
    }

    http.Response response = await send();
    if (response.statusCode == 401) {
      print('🔒 Token expiré (multipart), tentative de refresh...');
      final refreshed = await AuthService.refreshToken();
      if (refreshed) {
        response = await send();
      } else {
        print('❌ Refresh échoué — retour à la page de login');
        await AuthService.clearTokens();
        if (context != null) {
          Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
        }
      }
    }
    return response;
  }
}
