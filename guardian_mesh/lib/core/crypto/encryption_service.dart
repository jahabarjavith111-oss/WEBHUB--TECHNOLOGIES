import 'package:encrypt/encrypt.dart';

class EncryptionService {
  late final Key key;
  late final IV iv;
  late final Encrypter encrypter;

  EncryptionService() {
    // Session-based random key (default)
    key = Key.fromSecureRandom(32);
    iv = IV.fromSecureRandom(16);
    encrypter = Encrypter(AES(key));
  }

  // Named constructor for Mesh shared security
  EncryptionService.withKey(String keyString) {
    // In real app, keyString should be derived securely (e.g. HKDF)
    // Here we pad/truncate to 32 chars for AES-256
    final padded = keyString.padRight(32, '*').substring(0, 32);
    key = Key.fromUtf8(padded);
    iv = IV.fromLength(16); // Zero IV for deterministic Mesh broadcast (or random if we send IV)
    // For Mesh, we need to send IV with message, but for simple prototype we use fixed/zero or implied
    encrypter = Encrypter(AES(key));
  }

  List<int> encryptData(List<int> data) {
    final encrypted = encrypter.encryptBytes(data, iv: iv);
    return encrypted.bytes;
  }

  List<int> decryptData(List<int> data) {
    final encrypted = Encrypted(Uint8List.fromList(data));
    return encrypter.decryptBytes(encrypted, iv: iv);
  }
}
