/*import 'package:encrypt/encrypt.dart';

class CryptoService {
  // You should securely generate/store key or derive from user password (use PBKDF2)
  final Key key;

  CryptoService(String keyString)
      : key = Key.fromUtf8(keyString);

  final iv = IV.fromLength(16); // IV should match backend usage

  String encryptText(String plainText) {
    final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
    final encrypted = encrypter.encrypt(plainText, iv: iv);
    return encrypted.base64;
  }

  String decryptText(String cipherText) {
    final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
    final encrypted = Encrypted.fromBase64(cipherText);
    return encrypter.decrypt(encrypted, iv: iv);
  }
}*/

import 'package:encrypt/encrypt.dart' as enc;

class CryptoService {
  final enc.Key _key;
  // AES-256-CBC uses a 16-byte IV, which matches your Node.js crypto.IV_LENGTH
  static const int _ivLength = 16;

  CryptoService(String aesKey)
      : _key = enc.Key.fromUtf8(aesKey); // Key must be 32 bytes (256 bits)

  // Encrypts text and returns it in the 'iv:encrypted_hex' format
  String encryptText(String plainText) {
    // Create a new random IV for every encryption
    final iv = enc.IV.fromSecureRandom(_ivLength);
    final encrypter = enc.Encrypter(enc.AES(_key, mode: enc.AESMode.cbc));

    final encrypted = encrypter.encrypt(plainText, iv: iv);

    // Mimic the Node.js format: iv.toString('hex') + ':' + encrypted.toString('hex');
    // In 'dart:encrypt', base16 is hex.
    return '${iv.base16}:${encrypted.base16}';
  }

  // Decrypts text from the 'iv:encrypted_hex' format
  String decryptText(String encryptedText) {
    try {
      // Split the string into IV and encrypted data
      final parts = encryptedText.split(':');
      if (parts.length != 2) {
        throw Exception('Invalid encrypted text format');
      }

      final iv = enc.IV.fromBase16(parts[0]);
      final encrypted = enc.Encrypted.fromBase16(parts[1]);

      final encrypter = enc.Encrypter(enc.AES(_key, mode: enc.AESMode.cbc));

      // Decrypt using the extracted IV
      final decrypted = encrypter.decrypt(encrypted, iv: iv);
      return decrypted;
    } catch (e) {
      //print('Decryption error: $e');
      return 'Decryption Error'; // Handle errors gracefully in the UI
    }
  }
}
