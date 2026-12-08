import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'validation.dart';

class AuthService {
  AuthService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );
  final FlutterSecureStorage _storage;
  static const _entry = 'local_access_v1';

  Future<bool> isConfigured() async =>
      (await _storage.read(key: _entry)) != null;

  Future<String> configure(String password) async {
    if (await isConfigured())
      throw const AppException('El acceso ya está configurado.');
    if (password.length < 8)
      throw const AppException('Usa al menos 8 caracteres.');
    final random = Random.secure();
    final key = base64UrlEncode(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    await _storage.write(
      key: _entry,
      value: jsonEncode({'password': password, 'dbKey': key}),
    );
    return key;
  }

  Future<String> unlock(String password) async {
    final entry = await _storage.read(key: _entry);
    if (entry == null)
      throw const AppException('Configura primero una contraseña.');
    final data = jsonDecode(entry) as Map<String, dynamic>;
    if (data['password'] != password)
      throw const AppException('Contraseña incorrecta.');
    return data['dbKey'] as String;
  }
}
