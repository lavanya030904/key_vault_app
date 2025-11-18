// import 'package:flutter/material.dart';
// import '../services/api.dart';
// import '../crypto/encryption.dart';
// import 'dart:convert';

// class VaultScreen extends StatefulWidget {
//   final String token;
//   final VoidCallback onLogout;
//   final String aesKey; // must be 32-chars same key as backend AES

//   const VaultScreen({super.key,
//     required this.token,
//     required this.onLogout,
//     required this.aesKey,
//   });

//   @override
//   VaultScreenState createState() => VaultScreenState();
// }

// class VaultScreenState extends State<VaultScreen> {
//   final ApiService api = ApiService();
//   late CryptoService crypto;
//   List secrets = [];
//   bool loading = false;
//   String searchQuery = '';
//   String inputSecret = '';
//   String inputTags = '';
//   String? error;

//   @override
//   void initState() {
//     super.initState();
//     crypto = CryptoService(widget.aesKey);
//     fetchSecrets();
//   }

//   Future<void> fetchSecrets({String? q}) async {
//     setState(() => loading = true);
//     final path = (q != null && q.isNotEmpty) ? '/vault/search' : '/vault';
//     final response = await api.get(path, q != null ? {'q': q} : null);
//     setState(() => loading = false);

//     if (response.statusCode == 200) {
//       final parsed = jsonDecode(response.body);
//       setState(() {
//         secrets = parsed;
//       });
//     } else {
//       setState(() {
//         error = 'Could not load secrets';
//       });
//     }
//   }

//   Future<void> addSecret() async {
//     if (inputSecret.isEmpty) return;

//     try {
//       // encrypt locally before sending
//       final encryptedValue = crypto.encryptText(inputSecret);

//       final response = await api.post('/vault', {
//         'value': encryptedValue,
//         'tags': inputTags.split(',').map((e) => e.trim()).where((e) => e != '').toList()
//       });
//       if (response.statusCode == 201) {
//         setState(() {
//           inputSecret = '';
//           inputTags = '';
//           error = null;
//         });
//         fetchSecrets();
//       } else {
//         setState(() {
//           error = 'Failed to add secret';
//         });
//       }
//     } catch (e) {
//       setState(() {
//         error = 'Encryption or network error';
//       });
//     }
//   }

//   Future<void> deleteSecret(String id) async {
//     final response = await api.delete('/vault/$id');
//     if (response.statusCode == 200) {
//       fetchSecrets();
//     } else {
//       setState(() {
//         error = 'Failed to delete secret';
//       });
//     }
//   }

//   void onSearchChanged(String val) {
//     setState(() {
//       searchQuery = val;
//     });
//     fetchSecrets(q: val);
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//         appBar: AppBar(
//           title: const Text('My Vault'),
//           actions: [
//             IconButton(
//                 icon: const Icon(Icons.logout),
//                 onPressed: () {
//                   widget.onLogout();
//                 })
//           ],
//         ),
//         body: Padding(
//           padding: const EdgeInsets.all(16),
//           child: Column(
//             children: [
//               TextField(
//                 decoration: const InputDecoration(labelText: 'Search secrets'),
//                 onChanged: onSearchChanged,
//               ),
//               TextField(
//                 decoration: const InputDecoration(labelText: 'Secret'),
//                 onChanged: (v) => inputSecret = v,
//                 controller: TextEditingController(text: inputSecret),
//               ),
//               TextField(
//                 decoration: const InputDecoration(labelText: 'Tags (comma separated)'),
//                 onChanged: (v) => inputTags = v,
//                 controller: TextEditingController(text: inputTags),
//               ),
//               ElevatedButton(
//                 onPressed: addSecret,
//                 child: const Text('Add Secret'),
//               ),
//               if (error != null)
//                 Padding(
//                   padding: const EdgeInsets.all(8),
//                   child: Text(error!, style: const TextStyle(color: Colors.red)),
//                 ),
//               Expanded(
//                 child: loading
//                     ? const Center(child: CircularProgressIndicator())
//                     : ListView.builder(
//                         itemCount: secrets.length,
//                         itemBuilder: (ctx, i) {
//                           final s = secrets[i];
//                           // We have encrypted secrets stored on backend, decrypt here clients-side
//                           final encryptedValue = s['value'];
//                           String decryptedValue = 'Decrypt error';
//                           try {
//                             decryptedValue = crypto.decryptText(encryptedValue);
//                           } catch (_) {}

//                           return ListTile(
//                             title: Text(decryptedValue),
//                             subtitle: Text((s['tags'] ?? []).join(', ')),
//                             trailing: IconButton(
//                               icon: const Icon(Icons.delete, color: Colors.red),
//                               onPressed: () => deleteSecret(s['id']),
//                             ),
//                           );
//                         },
//                       ),
//               ),
//             ],
//           ),
//         ));
//   }
// }

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api.dart';
import '../services/auth.dart'; // Import AuthService
import '../crypto/encryption.dart';
import 'dart:convert';

class VaultScreen extends StatefulWidget {
  // No token or onLogout required!
  final String aesKey; // must be 32-chars same key as backend AES

  const VaultScreen({
    super.key,
    required this.aesKey,
  });

  @override
  VaultScreenState createState() => VaultScreenState();
}

class VaultScreenState extends State<VaultScreen> {
  final ApiService api = ApiService();
  late CryptoService crypto;
  List secrets = [];
  bool loading = false;
  String searchQuery = '';
  String inputSecret = '';
  String inputTags = '';
  String? error;

  @override
  void initState() {
    super.initState();
    crypto = CryptoService(widget.aesKey);
    fetchSecrets();
  }

  Future<void> fetchSecrets({String? q}) async {
    // ... (rest of the function is unchanged)
    setState(() => loading = true);
    final path = (q != null && q.isNotEmpty) ? '/vault/search' : '/vault';
    final response = await api.get(path, q != null ? {'q': q} : null);
    setState(() => loading = false);

    if (response.statusCode == 200) {
      final parsed = jsonDecode(response.body);
      setState(() {
        secrets = parsed;
      });
    } else if (response.statusCode == 401) {
      // Token expired or invalid, log out user
      if (mounted) {
        Provider.of<AuthService>(context, listen: false).deleteToken();
      }
    } else {
      setState(() {
        error = 'Could not load secrets';
      });
    }
  }

  Future<void> addSecret() async {
    // ... (rest of the function is unchanged)
    if (inputSecret.isEmpty) return;

    try {
      // encrypt locally before sending
      final encryptedValue = crypto.encryptText(inputSecret);

      final response = await api.post('/vault', {
        'value': encryptedValue,
        'tags': inputTags
            .split(',')
            .map((e) => e.trim())
            .where((e) => e != '')
            .toList()
      });
      if (response.statusCode == 201) {
        setState(() {
          inputSecret = '';
          inputTags = '';
          error = null;
        });
        fetchSecrets();
      } else {
        setState(() {
          error = 'Failed to add secret';
        });
      }
    } catch (e) {
      setState(() {
        error = 'Encryption or network error';
      });
    }
  }

  Future<void> deleteSecret(String id) async {
    // ... (rest of the function is unchanged)
    final response = await api.delete('/vault/$id');
    if (response.statusCode == 200) {
      fetchSecrets();
    } else {
      setState(() {
        error = 'Failed to delete secret';
      });
    }
  }

  void onSearchChanged(String val) {
    // ... (rest of the function is unchanged)
    setState(() {
      searchQuery = val;
    });
    fetchSecrets(q: val);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text('My Vault'),
          actions: [
            IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () {
                  // Call the AuthService to log out
                  Provider.of<AuthService>(context, listen: false)
                      .deleteToken();
                })
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // ... (rest of the UI is unchanged)
              TextField(
                decoration: const InputDecoration(labelText: 'Search secrets'),
                onChanged: onSearchChanged,
              ),
              TextField(
                decoration: const InputDecoration(labelText: 'Secret'),
                onChanged: (v) => inputSecret = v,
                controller: TextEditingController(text: inputSecret),
              ),
              TextField(
                decoration:
                    const InputDecoration(labelText: 'Tags (comma separated)'),
                onChanged: (v) => inputTags = v,
                controller: TextEditingController(text: inputTags),
              ),
              ElevatedButton(
                onPressed: addSecret,
                child: const Text('Add Secret'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child:
                      Text(error!, style: const TextStyle(color: Colors.red)),
                ),
              Expanded(
                child: loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.builder(
                        itemCount: secrets.length,
                        itemBuilder: (ctx, i) {
                          final s = secrets[i];
                          // We have encrypted secrets stored on backend, decrypt here clients-side
                          final encryptedValue = s['value'];
                          String decryptedValue = 'Decrypt error';
                          try {
                            decryptedValue = crypto.decryptText(encryptedValue);
                          } catch (_) {}

                          return ListTile(
                            title: Text(decryptedValue),
                            subtitle: Text((s['tags'] ?? []).join(', ')),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => deleteSecret(s['id']),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ));
  }
}
