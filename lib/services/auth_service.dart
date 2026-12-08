import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'validation.dart';

const _passwordIterations = 100000;

String _derivePasswordHash((String, List<int>, int) input) {
  final (password, salt, iterations) = input;
  final hmac = Hmac(sha256, utf8.encode(password));
  final block = ByteData(4)..setUint32(0, 1);
  var value = hmac.convert([...salt, ...block.buffer.asUint8List()]).bytes;
  final result = Uint8List.fromList(value);
  for (var iteration = 1; iteration < iterations; iteration++) {
    value = hmac.convert(value).bytes;
    for (var index = 0; index < result.length; index++) {
      result[index] ^= value[index];
    }
  }
  return base64UrlEncode(result);
}

bool _constantTimeEquals(String first, String second) {
  final a = utf8.encode(first);
  final b = utf8.encode(second);
  if (a.isEmpty || b.isEmpty) return a.isEmpty && b.isEmpty;
  var difference = a.length ^ b.length;
  for (var index = 0; index < a.length; index++) {
    difference |= a[index] ^ b[index % b.length];
  }
  return difference == 0;
}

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
    if (password.length > 128)
      throw const AppException(
        'La contraseña no puede superar 128 caracteres.',
      );
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final key = base64UrlEncode(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    await _save(password: password, salt: salt, databaseKey: key);
    return key;
  }

  Future<String> unlock(String password) async {
    final entry = await _storage.read(key: _entry);
    if (entry == null)
      throw const AppException('Configura primero una contraseña.');
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(entry) as Map<String, dynamic>;
    } on Object {
      throw const AppException('Los datos de acceso local están dañados.');
    }
    final databaseKey = data['dbKey'];
    if (databaseKey is! String || databaseKey.isEmpty) {
      throw const AppException('Los datos de acceso local están dañados.');
    }

    // Migra instalaciones creadas por la primera versión sin perder su BD.
    final legacyPassword = data['password'];
    if (legacyPassword is String) {
      if (!_constantTimeEquals(legacyPassword, password)) {
        throw const AppException('Contraseña incorrecta.');
      }
      final random = Random.secure();
      final salt = List<int>.generate(16, (_) => random.nextInt(256));
      await _save(password: password, salt: salt, databaseKey: databaseKey);
      return databaseKey;
    }

    final saltValue = data['salt'];
    final storedHash = data['passwordHash'];
    final iterations = data['iterations'];
    if (saltValue is! String ||
        storedHash is! String ||
        storedHash.isEmpty ||
        iterations is! int ||
        iterations < 1) {
      throw const AppException('Los datos de acceso local están dañados.');
    }
    final List<int> salt;
    try {
      salt = base64Url.decode(saltValue);
    } on FormatException {
      throw const AppException('Los datos de acceso local están dañados.');
    }
    final candidate = await Isolate.run(
      () => _derivePasswordHash((password, salt, iterations)),
    );
    if (!_constantTimeEquals(storedHash, candidate)) {
      throw const AppException('Contraseña incorrecta.');
    }
    return databaseKey;
  }

  Future<void> _save({
    required String password,
    required List<int> salt,
    required String databaseKey,
  }) async {
    final hash = await Isolate.run(
      () => _derivePasswordHash((password, salt, _passwordIterations)),
    );
    await _storage.write(
      key: _entry,
      value: jsonEncode({
        'version': 2,
        'salt': base64UrlEncode(salt),
        'passwordHash': hash,
        'iterations': _passwordIterations,
        'dbKey': databaseKey,
      }),
    );
  }
}
