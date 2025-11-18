// import 'package:flutter/material.dart';
// import 'services/auth.dart';
// import 'pages/login.dart';
// import 'pages/signup.dart';
// import 'pages/vault.dart';
// import 'pages/enable_2fa.dart';

// void main() {
//   runApp(const KeyVaultApp());
// }

// class KeyVaultApp extends StatefulWidget {
//   const KeyVaultApp({super.key});

//   @override
//   State<KeyVaultApp> createState() => _KeyVaultAppState();
// }

// class _KeyVaultAppState extends State<KeyVaultApp> {
//   String? jwtToken;
//   final String aesKey = '0123456789abcdef0123456789abcdef'; // Must match backend

//   @override
//   void initState() {
//     super.initState();
//     _loadToken();
//   }

//   Future<void> _loadToken() async {
//     final token = await AuthService().getToken();
//     setState(() {
//       jwtToken = token;
//     });
//   }

//   void _setToken(String? token) async {
//     if (token != null) {
//       await AuthService().saveToken(token);
//     } else {
//       await AuthService().deleteToken();
//     }
//     setState(() {
//       jwtToken = token;
//     });
//   }

//   void _logout() {
//     _setToken(null);
//   }

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'Key Vault',
//       theme: ThemeData(
//         primarySwatch: Colors.indigo,
//         useMaterial3: true,
//       ),
//       routes: {
//         '/signup': (context) => const SignupScreen(),
//         '/login': (context) => LoginScreen(onLoggedIn: _setToken),
//         '/2fa': (context) => const Enable2FAScreen(),
//       },
//       home: jwtToken == null
//           ? LoginScreen(onLoggedIn: _setToken)
//           : VaultScreen(
//               token: jwtToken!,
//               onLogout: _logout,
//               aesKey: aesKey,
//             ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/auth.dart';
import 'pages/login.dart';
import 'pages/signup.dart';
import 'pages/vault.dart';
import 'pages/enable_2fa.dart';

void main() {
  runApp(
    // 1. Wrap your app in a ChangeNotifierProvider
    ChangeNotifierProvider(
      create: (context) => AuthService(),
      child: const KeyVaultApp(),
    ),
  );
}

class KeyVaultApp extends StatelessWidget {
  const KeyVaultApp({super.key});

  final String aesKey =
      '0123456789abcdef0123456789abcdef'; // Must match backend

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Key Vault',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
      ),
      // 2. Define routes for secondary pages
      routes: {
        '/signup': (context) => const SignupScreen(),
        '/2fa': (context) => const Enable2FAScreen(),
      },
      // 3. Use a Consumer to decide which "home" page to show
      home: Consumer<AuthService>(
        builder: (context, auth, child) {
          if (auth.isLoading) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (auth.isLoggedIn) {
            // User is logged in, show Vault
            return VaultScreen(aesKey: aesKey);
          } else {
            // User is not logged in, show Login
            return const LoginScreen();
          }
        },
      ),
    );
  }
}
