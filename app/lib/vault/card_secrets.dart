import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Full card numbers. They live in Android Keystore storage, never in the database.
/// Only the number is kept: there is no place for a CVV, PIN or OTP anywhere.
abstract class CardSecrets {
  Future<void> write(String ref, String number);
  Future<String?> read(String ref);
  Future<void> delete(String ref);
}

class SecureCardSecrets implements CardSecrets {
  const SecureCardSecrets([this._s = const FlutterSecureStorage()]);
  final FlutterSecureStorage _s;

  @override
  Future<void> write(String ref, String number) => _s.write(key: ref, value: number);

  @override
  Future<String?> read(String ref) => _s.read(key: ref);

  @override
  Future<void> delete(String ref) => _s.delete(key: ref);
}

final cardSecretsProvider = Provider<CardSecrets>((ref) => const SecureCardSecrets());
