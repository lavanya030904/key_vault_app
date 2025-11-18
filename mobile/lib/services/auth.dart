// import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// class AuthService {
//   static const _storage = FlutterSecureStorage();

//   Future<void> saveToken(String token) async => await _storage.write(key: 'jwt', value: token);

//   Future<String?> getToken() async => await _storage.read(key: 'jwt');

//   Future<void> deleteToken() async => await _storage.delete(key: 'jwt');
// }

// import 'dart:convert';
// import 'package:flutter/material.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'api.dart'; // Make sure you have your ApiService

// class AuthService with ChangeNotifier {
//   static const _storage = FlutterSecureStorage();
//   final ApiService _api = ApiService();

//   String? _token;
//   bool _isLoading = false;

//   String? get token => _token;
//   bool get isLoading => _isLoading;

//   // Getter to check if user is logged in
//   bool get isLoggedIn => _token != null;

//   AuthService() {
//     // Load the token from storage when the app starts
//     _loadTokenFromStorage();
//   }

//   void _setLoading(bool loading) {
//     _isLoading = loading;
//     notifyListeners();
//   }

//   Future<void> _loadTokenFromStorage() async {
//     _setLoading(true);
//     _token = await _storage.read(key: 'jwt');
//     _setLoading(false);
//   }

//   // Call this to save the token and notify the app
//   Future<void> saveToken(String token) async {
//     await _storage.write(key: 'jwt', value: token);
//     _token = token;
//     notifyListeners();
//   }

//   // Call this to log out and notify the app
//   Future<void> deleteToken() async {
//     await _storage.delete(key: 'jwt');
//     _token = null;
//     notifyListeners();
//   }

//   // --- Real API Methods ---

//   /// Attempts to log in.
//   /// Returns 200 on success, 206 for 2FA, or error code.
//   Future<int> login(String email, String password) async {
//     _setLoading(true);
//     try {
//       final response = await _api.post('/auth/login', {
//         'email': email,
//         'password': password,
//       });

//       if (response.statusCode == 200) {
//         final data = jsonDecode(response.body);
//         await saveToken(data['token']);
//       }

//       _setLoading(false);
//       return response.statusCode;
//     } catch (e) {
//       //print('Login error: $e');
//       _setLoading(false);
//       return 500; // Network or other error
//     }
//   }

//   /// Attempts to verify 2FA.
//   /// Returns true on success, false on failure.
//   Future<bool> verify2FA(String email, String otpToken) async {
//     _setLoading(true);
//     try {
//       final response = await _api.post('/auth/2fa/login', {
//         'email': email,
//         'token': otpToken,
//       });

//       if (response.statusCode == 200) {
//         final data = jsonDecode(response.body);
//         await saveToken(data['token']);
//         _setLoading(false);
//         return true;
//       }

//       _setLoading(false);
//       return false;
//     } catch (e) {
//       //print('2FA Verify error: $e');
//       _setLoading(false);
//       return false;
//     }
//   }

//   /// Attempts to sign up.
//   /// Returns true on success, false on failure.
//   Future<bool> signup(String email, String password) async {
//     _setLoading(true);
//     try {
//       final response = await _api.post('/auth/signup', {
//         'email': email,
//         'password': password,
//       });
//       _setLoading(false);
//       return response.statusCode == 201;
//     } catch (e) {
//       //print('Signup error: $e');
//       _setLoading(false);
//       return false;
//     }
//   }
// }

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'api.dart';

class AuthService with ChangeNotifier {
  static const _storage = FlutterSecureStorage();
  final ApiService _api = ApiService();

  String? _token;
  bool _isLoading = false;

  String? get token => _token;
  bool get isLoading => _isLoading;

  bool get isLoggedIn => _token != null;

  AuthService() {
    _loadTokenFromStorage();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  Future<void> _loadTokenFromStorage() async {
    _setLoading(true);
    _token = await _storage.read(key: 'jwt');
    _setLoading(false);
  }

  Future<void> saveToken(String token) async {
    await _storage.write(key: 'jwt', value: token);
    _token = token;
    notifyListeners();
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: 'jwt');
    _token = null;
    notifyListeners();
  }

  // ... (login, verify2FA, and signup methods remain the same) ...
  // [FROM PREVIOUS STEP]
  Future<int> login(String email, String password) async {
    _setLoading(true);
    try {
      final response = await _api.post('/auth/login', {
        'email': email,
        'password': password,
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await saveToken(data['token']);
      }

      _setLoading(false);
      return response.statusCode;
    } catch (e) {
      //print('Login error: $e');
      _setLoading(false);
      return 500; // Network or other error
    }
  }

  Future<bool> verify2FA(String email, String otpToken) async {
    _setLoading(true);
    try {
      final response = await _api.post('/auth/2fa/login', {
        'email': email,
        'token': otpToken,
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await saveToken(data['token']);
        _setLoading(false);
        return true;
      }
      _setLoading(false);
      return false;
    } catch (e) {
      //print('2FA Verify error: $e');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signup(String email, String password) async {
    _setLoading(true);
    try {
      final response = await _api.post('/auth/signup', {
        'email': email,
        'password': password,
      });
      _setLoading(false);
      return response.statusCode == 201;
    } catch (e) {
      //print('Signup error: $e');
      _setLoading(false);
      return false;
    }
  }
  // [END FROM PREVIOUS STEP]

  // --- (New) Generate 2FA ---
  Future<Map<String, dynamic>?> generate2FA() async {
    _setLoading(true);
    try {
      final response = await _api.get('/auth/2fa/generate');
      _setLoading(false);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      //print('Generate 2FA error: $e');
      _setLoading(false);
      return null;
    }
  }

  // --- (New) Enable 2FA ---
  Future<bool> enable2FA(String otpToken) async {
    _setLoading(true);
    try {
      final response = await _api.post('/auth/2fa/enable', {
        'token': otpToken,
      });
      _setLoading(false);

      return response.statusCode == 200;
    } catch (e) {
      //print('Enable 2FA error: $e');
      _setLoading(false);
      return false;
    }
  }
}
