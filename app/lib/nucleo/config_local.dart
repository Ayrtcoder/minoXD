import 'dart:convert';

import 'package:mino_shared/mino_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lo que el celular recuerda entre usos: el servidor elegido y la sesión.
class ConfigLocal {
  ConfigLocal(this._prefs);
  final SharedPreferences _prefs;

  static const _claveServidor = 'url_servidor';
  static const _claveToken = 'token';
  static const _claveUsuario = 'usuario';

  String? get urlServidor => _prefs.getString(_claveServidor);
  String? get token => _prefs.getString(_claveToken);

  Usuario? get usuario {
    final texto = _prefs.getString(_claveUsuario);
    if (texto == null) return null;
    try {
      return Usuario.fromJson(jsonDecode(texto) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> guardarServidor(String? url) => url == null
      ? _prefs.remove(_claveServidor)
      : _prefs.setString(_claveServidor, url);

  Future<void> guardarSesion(String token, Usuario usuario) async {
    await _prefs.setString(_claveToken, token);
    await _prefs.setString(_claveUsuario, jsonEncode(usuario.toJson()));
  }

  Future<void> borrarSesion() async {
    await _prefs.remove(_claveToken);
    await _prefs.remove(_claveUsuario);
  }
}
