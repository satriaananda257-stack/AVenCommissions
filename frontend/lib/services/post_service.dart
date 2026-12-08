import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'storage_service.dart';

class PostService {
  static String get _base {
    if (kIsWeb) return 'http://localhost:5000/api/v1';
    return kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';
  }

  static Future<List<Map<String, dynamic>>> getPosts() async {
    try {
      final token = await StorageService.getToken();
      final res = await http.get(
        Uri.parse('$_base/posts'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return List<Map<String, dynamic>>.from(data['data']['posts']);
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<bool> likePost(int postId) async {
    try {
      final token = await StorageService.getToken();
      final res = await http.post(
        Uri.parse('$_base/posts/$postId/like'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> unlikePost(int postId) async {
    try {
      final token = await StorageService.getToken();
      final res = await http.delete(
        Uri.parse('$_base/posts/$postId/like'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> favoritePost(int postId) async {
    try {
      final token = await StorageService.getToken();
      final res = await http.post(
        Uri.parse('$_base/posts/$postId/favorite'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> unfavoritePost(int postId) async {
    try {
      final token = await StorageService.getToken();
      final res = await http.delete(
        Uri.parse('$_base/posts/$postId/favorite'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> deletePost(int postId) async {
    try {
      final token = await StorageService.getToken();
      final res = await http.delete(
        Uri.parse('$_base/posts/$postId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}






