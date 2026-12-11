import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

class ApiService {
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:5000/api/v1';
    return 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';
  }

  // Header wajib untuk VS Code dev tunnel agar tidak di-block interstitial page
  static Map<String, String> get _tunnelHeaders => kIsWeb
      ? {'Content-Type': 'application/json'}
      : {
          'Content-Type': 'application/json',
          'X-Tunnel-Skip-Browser-Session': 'true',
        };

  static Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/categories'), headers: _tunnelHeaders)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return List<Map<String, dynamic>>.from(data['data']['categories']);
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getServices() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/services'), headers: _tunnelHeaders)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return List<Map<String, dynamic>>.from(data['data']['services']);
      }
      // ignore: avoid_print
      print('[ApiService] getServices failed: ${res.statusCode} ${res.body.substring(0, 200)}');
      return [];
    } catch (e) {
      // ignore: avoid_print
      print('[ApiService] getServices error: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getArtists() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/artists'), headers: _tunnelHeaders)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return List<Map<String, dynamic>>.from(data['data']['artists']);
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}
