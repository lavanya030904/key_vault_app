import 'package:flutter/material.dart';
import '../services/api.dart';
import 'dart:convert';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  String email = '';
  String password = '';
  String? error;
  String? success;
  bool loading = false;

  void handleSignup() async {
    setState(() {
      loading = true;
      error = null;
      success = null;
    });
    final response = await ApiService().post('/auth/signup', {
      'email': email,
      'password': password,
    });
    setState(() => loading = false);

    if (response.statusCode == 201) {
      setState(() {
        success = 'Signup success! Please log in.';
      });
    } else if (response.statusCode == 400) {
      final data = jsonDecode(response.body);
      setState(() {
        error = data.msg ?? 'Signup failed';
      });
    } else {
      setState(() {
        error = 'Signup failed, try again later.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sign up')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          if (success != null)
            Text(success!, style: const TextStyle(color: Colors.green)),
          TextField(
            decoration: const InputDecoration(labelText: 'Email'),
            onChanged: (val) => email = val,
          ),
          TextField(
            decoration: const InputDecoration(labelText: 'Password'),
            obscureText: true,
            onChanged: (val) => password = val,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: loading ? null : handleSignup,
            child: loading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Sign up'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to login'),
          ),
        ]),
      ),
    );
  }
}
