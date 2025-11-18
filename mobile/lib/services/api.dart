import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  static const baseUrl = 'http://10.0.2.2:5000/api';
  final storage = const FlutterSecureStorage();

  Future<String?> _getToken() async => await storage.read(key: 'jwt');

  Future<http.Response> post(String path, Map<String, dynamic> body) async {
    final token = await _getToken();
    return await http.post(Uri.parse('$baseUrl$path'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body));
  }

  Future<http.Response> get(String path, [Map<String, String>? queryParams]) async {
    final token = await _getToken();
    var url = Uri.parse('$baseUrl$path');
    if (queryParams != null) {
      url = url.replace(queryParameters: queryParams);
    }
    return await http.get(url, headers: {
      if (token != null) 'Authorization': 'Bearer $token',
    });
  }

  Future<http.Response> delete(String path) async {
    final token = await _getToken();
    return await http.delete(Uri.parse('$baseUrl$path'), headers: {
      if (token != null) 'Authorization': 'Bearer $token',
    });
  }
}
