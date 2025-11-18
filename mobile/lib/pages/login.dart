// // A minimal Flutter login page with 2FA handling and secure JWT storage
// import 'package:flutter/material.dart';
// import '../services/api.dart';
// import 'dart:convert';

// class LoginScreen extends StatefulWidget {
//   final Function(String) onLoggedIn;
//   const LoginScreen({super.key, required this.onLoggedIn});

//   @override
//   State<LoginScreen> createState() => _LoginScreenState();
// }

// class _LoginScreenState extends State<LoginScreen> {
//   String email = '';
//   String password = '';
//   String? error;
//   bool loading = false;

//   // For 2FA OTP input
//   bool needOtp = false;
//   String otpToken = '';
//   bool otpVerifying = false;

//   void handleLogin() async {
//     setState(() {
//       loading = true;
//       error = null;
//       needOtp = false;
//     });
//     final response = await ApiService().post('/auth/login', {
//       'email': email,
//       'password': password,
//     });

//     setState(() => loading = false);
//     if (response.statusCode == 200) {
//       final data = jsonDecode(response.body);
//       widget.onLoggedIn(data['token']);
//     } else if (response.statusCode == 206) {
//       // 2FA required
//       setState(() {
//         needOtp = true;
//       });
//     } else {
//       setState(() {
//         error = 'Invalid login credentials';
//       });
//     }
//   }

//   void verify2FA() async {
//     setState(() {
//       otpVerifying = true;
//       error = null;
//     });
//     final response = await ApiService().post('/auth/2fa/login', {
//       'email': email,
//       'token': otpToken,
//     });
//     setState(() {
//       otpVerifying = false;
//     });

//     if (response.statusCode == 200) {
//       final data = jsonDecode(response.body);
//       widget.onLoggedIn(data['token']);
//     } else {
//       setState(() {
//         error = 'Invalid 2FA OTP token';
//       });
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Login')),
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(children: [
//           if (error != null)
//             Padding(
//               padding: const EdgeInsets.only(bottom: 16),
//               child: Text(error!, style: const TextStyle(color: Colors.red)),
//             ),
//           TextField(
//             decoration: const InputDecoration(labelText: 'Email'),
//             keyboardType: TextInputType.emailAddress,
//             onChanged: (val) => email = val,
//           ),
//           TextField(
//             decoration: const InputDecoration(labelText: 'Password'),
//             obscureText: true,
//             onChanged: (val) => password = val,
//           ),
//           if (needOtp)
//             TextField(
//               decoration: const InputDecoration(labelText: 'Enter 2FA OTP'),
//               maxLength: 6,
//               keyboardType: TextInputType.number,
//               onChanged: (val) => otpToken = val,
//             ),
//           const SizedBox(height: 20),
//           if (needOtp)
//             ElevatedButton(
//               onPressed: otpVerifying ? null : verify2FA,
//               child: otpVerifying
//                   ? const CircularProgressIndicator(color: Colors.white)
//                   : const Text('Verify OTP'),
//             )
//           else
//             ElevatedButton(
//               onPressed: loading ? null : handleLogin,
//               child: loading
//                   ? const CircularProgressIndicator(color: Colors.white)
//                   : const Text('Login'),
//             ),
//           TextButton(
//             onPressed: () => Navigator.pushNamed(context, '/signup'),
//             child: const Text('Sign up instead'),
//           ),
//         ]),
//       ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth.dart';

class LoginScreen extends StatefulWidget {
  // No more onLoggedIn callback!
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpController = TextEditingController();

  String? error;
  bool needOtp = false;

  Future<void> handleLogin() async {
    // Get the AuthService, but don't listen to changes
    final auth = Provider.of<AuthService>(context, listen: false);

    setState(() {
      error = null;
      needOtp = false;
    });

    final statusCode = await auth.login(
      _emailController.text,
      _passwordController.text,
    );

    // Navigation is handled automatically by the Consumer in main.dart

    if (statusCode == 206) {
      setState(() {
        needOtp = true;
      });
    } else if (statusCode != 200) {
      setState(() {
        error = 'Invalid login credentials';
      });
    }
  }

  Future<void> verify2FA() async {
    final auth = Provider.of<AuthService>(context, listen: false);

    setState(() {
      error = null;
    });

    final success = await auth.verify2FA(
      _emailController.text,
      _otpController.text,
    );

    if (!success) {
      setState(() {
        error = 'Invalid 2FA OTP token';
      });
    }
    // Navigation is handled automatically if successful
  }

  @override
  Widget build(BuildContext context) {
    // Get loading state from the provider
    final bool isLoading = context.watch<AuthService>().isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
          TextField(
            controller: _emailController,
            decoration: const InputDecoration(labelText: 'Email'),
            keyboardType: TextInputType.emailAddress,
            readOnly: needOtp || isLoading, // Disable if showing OTP
          ),
          TextField(
            controller: _passwordController,
            decoration: const InputDecoration(labelText: 'Password'),
            obscureText: true,
            readOnly: needOtp || isLoading, // Disable if showing OTP
          ),
          if (needOtp)
            TextField(
              controller: _otpController,
              decoration: const InputDecoration(labelText: 'Enter 2FA OTP'),
              maxLength: 6,
              keyboardType: TextInputType.number,
              readOnly: isLoading,
            ),
          const SizedBox(height: 20),
          if (needOtp)
            ElevatedButton(
              onPressed: isLoading ? null : verify2FA,
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Verify OTP'),
            )
          else
            ElevatedButton(
              onPressed: isLoading ? null : handleLogin,
              child: isLoading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Login'),
            ),
          TextButton(
            onPressed: isLoading
                ? null
                : () => Navigator.pushNamed(context, '/signup'),
            child: const Text('Sign up instead'),
          ),
        ]),
      ),
    );
  }
}
