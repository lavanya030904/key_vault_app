// import 'package:flutter/material.dart';
// import 'dart:convert';
// import '../services/api.dart';

// class Enable2FAScreen extends StatefulWidget {
//   const Enable2FAScreen({super.key});

//   @override
//   Enable2FAScreenState createState() => Enable2FAScreenState();
// }

// class Enable2FAScreenState extends State<Enable2FAScreen> {
//   String? qrDataUrl;
//   String? secret;
//   String token = '';
//   bool loading = false;
//   String? error;
//   String? confirmation;

//   void fetch2FASetup() async {
//     setState(() {
//       loading = true;
//       error = null;
//     });
//     final response = await ApiService().post('/auth/2fa/setup', {});
//     setState(() {
//       loading = false;
//     });
//     if (response.statusCode == 200) {
//       final data = jsonDecode(response.body);
//       qrDataUrl = data['qr'];
//       secret = data['secret'];
//       setState(() {});
//     } else {
//       setState(() {
//         error = 'Failed to fetch 2FA QR code';
//       });
//     }
//   }

//   void verifyToken() async {
//     if (token.length != 6) {
//       setState(() {
//         error = 'Enter a valid 6-digit token';
//       });
//       return;
//     }
//     setState(() {
//       loading = true;
//       error = null;
//     });
//     final res = await ApiService().post('/auth/2fa/verify', {'token': token});
//     setState(() {
//       loading = false;
//     });

//     if (res.statusCode == 200) {
//       setState(() {
//         confirmation = '2FA enabled successfully!';
//       });
//     } else {
//       setState(() {
//         error = 'Invalid token';
//       });
//     }
//   }

//   @override
//   void initState() {
//     super.initState();
//     fetch2FASetup();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Enable 2FA')),
//       body: Padding(
//         padding: const EdgeInsets.all(16),
//         child: Column(children: [
//           if (error != null)
//             Text(error!, style: const TextStyle(color: Colors.red)),
//           if (confirmation != null)
//             Text(confirmation!, style: const TextStyle(color: Colors.green)),
//           if (qrDataUrl != null)
//             Image.memory(
//               base64Decode(qrDataUrl!.split(',')[1]),
//               width: 200,
//               height: 200,
//             ),
//           TextField(
//             decoration: const InputDecoration(labelText: 'Enter OTP token'),
//             keyboardType: TextInputType.number,
//             maxLength: 6,
//             onChanged: (v) => token = v,
//           ),
//           ElevatedButton(
//             onPressed: loading ? null : verifyToken,
//             child: loading
//                 ? const CircularProgressIndicator(color: Colors.white)
//                 : const Text('Verify'),
//           )
//         ]),
//       ),
//     );
//   }
// }

// ignore_for_file: use_build_context_synchronously, non_constant_identifier_names

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/auth.dart';

class Enable2FAScreen extends StatefulWidget {
  const Enable2FAScreen({super.key});

  @override
  State<Enable2FAScreen> createState() => _Enable2FAScreenState();
}

class _Enable2FAScreenState extends State<Enable2FAScreen> {
  final _otpController = TextEditingController();
  String? _error;

  // This will hold the data from the /2fa/generate endpoint
  Future<Map<String, dynamic>?>? _2faDataFuture;

  @override
  void initState() {
    super.initState();
    // Fetch the 2FA data as soon as the widget is initialized
    _2faDataFuture =
        Provider.of<AuthService>(context, listen: false).generate2FA();
  }

  void _verifyAndEnable() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    setState(() {
      _error = null;
    });

    final success = await auth.enable2FA(_otpController.text);

    if (success) {
      // Show success and pop back
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('2FA Enabled Successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop();
    } else {
      setState(() {
        _error = 'Invalid OTP. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoading = context.watch<AuthService>().isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Enable 2FA')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: FutureBuilder<Map<String, dynamic>?>(
          future: _2faDataFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError ||
                !snapshot.hasData ||
                snapshot.data == null) {
              return const Center(
                child: Text('Could not load 2FA data. Please try again.'),
              );
            }

            final data = snapshot.data!;
            final String secret = data['secret'];
            final String qrCodeDataUrl = data['qrCodeDataUrl'];

            return SingleChildScrollView(
              child: Column(
                children: [
                  const Text(
                    'Scan this QR code with your authenticator app (like Google Authenticator, Authy, etc.)',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Container(
                    color: Colors.white, // QR code needs a white background
                    padding: const EdgeInsets.all(16),
                    child: QrImageView(
                      data: qrCodeDataUrl,
                      version: QrVersions.auto,
                      size: 200.0,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Or enter this key manually:'),
                  Text(
                    secret,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        fontFamily: 'monospace' // Easier to read
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 30),
                  TextField(
                    controller: _otpController,
                    decoration: const InputDecoration(
                      labelText: 'Enter 6-digit OTP',
                      border: OutlineInputBorder(),
                    ),
                    maxLength: 6,
                    keyboardType: TextInputType.number,
                    readOnly: isLoading,
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(_error!,
                          style: const TextStyle(color: Colors.red)),
                    ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: isLoading ? null : _verifyAndEnable,
                    child: isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Verify & Enable'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
