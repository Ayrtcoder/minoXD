import 'dart:convert';
import 'dart:math';

import 'package:bcrypt/bcrypt.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:mino_shared/mino_shared.dart';

import '../error_api.dart';
import '../repositorios/repositorios.dart';

/// PIN con hash bcrypt y sesiones con token JWT.
class ServicioAutenticacion {
  ServicioAutenticacion(
    this._repos, {
    this.costoBcrypt = 10,
    this.duracionSesion = const Duration(hours: 12),
  }) : _clave = SecretKey(_secreto(_repos));

  final Repositorios _repos;

  /// Cuánto trabajo cuesta calcular un hash (más alto = más lento y seguro).
  /// Las pruebas usan un valor bajo para ir rápido.
  final int costoBcrypt;
  final Duration duracionSesion;
  final SecretKey _clave;

  static const maxIntentos = 5;
  static const bloqueo = Duration(minutes: 1);
  final _fallidos = <String, ({int intentos, DateTime hasta})>{};

  /// El secreto para firmar los tokens se crea al azar la primera vez y se
  /// guarda en la base de datos (así los tokens sobreviven a un reinicio).
  static String _secreto(Repositorios repos) {
    final guardado = repos.configuracion.leer(ClavesConfig.secretoJwt);
    if (guardado != null) return guardado;
    final azar = Random.secure();
    final nuevo = base64Url.encode(List.generate(32, (_) => azar.nextInt(256)));
    repos.configuracion.guardar(ClavesConfig.secretoJwt, nuevo);
    return nuevo;
  }

  static final _formatoPin = RegExp(r'^\d{4,6}$');

  static void validarFormatoPin(String pin) {
    if (!_formatoPin.hasMatch(pin)) {
      throw const ErrorApi.datosInvalidos('El PIN debe tener de 4 a 6 dígitos');
    }
  }

  String hashPin(String pin) {
    validarFormatoPin(pin);
    return BCrypt.hashpw(pin, BCrypt.gensalt(logRounds: costoBcrypt));
  }

  /// Comprueba el PIN y devuelve un token de sesión.
  ({String token, Usuario usuario}) iniciarSesion(String usuarioId, String pin) {
    final usuario = _repos.usuarios.buscar(usuarioId);
    if (usuario == null || !usuario.activo) {
      throw const ErrorApi.noAutenticado('Usuario no encontrado o desactivado');
    }

    final bloqueado = _fallidos[usuarioId];
    final ahora = DateTime.now();
    if (bloqueado != null &&
        bloqueado.intentos >= maxIntentos &&
        ahora.isBefore(bloqueado.hasta)) {
      final segundos = bloqueado.hasta.difference(ahora).inSeconds + 1;
      throw ErrorApi.demasiados(
          'Demasiados intentos. Espera $segundos segundos e inténtalo otra vez');
    }

    if (!BCrypt.checkpw(pin, _repos.usuarios.pinHash(usuarioId)!)) {
      final intentos = (bloqueado?.intentos ?? 0) % maxIntentos + 1;
      _fallidos[usuarioId] = (intentos: intentos, hasta: ahora.add(bloqueo));
      throw const ErrorApi.noAutenticado('PIN incorrecto');
    }
    _fallidos.remove(usuarioId);

    final token = JWT({'rol': usuario.rol.codigo}, subject: usuario.id)
        .sign(_clave, expiresIn: duracionSesion);
    return (token: token, usuario: usuario);
  }

  /// Valida el token y devuelve el usuario (consultado de nuevo, por si fue
  /// desactivado o cambió de rol después de iniciar sesión).
  Usuario verificarToken(String token) {
    final String? id;
    try {
      id = JWT.verify(token, _clave).subject;
    } on JWTExpiredException {
      throw const ErrorApi.noAutenticado('La sesión expiró. Vuelve a ingresar');
    } on JWTException {
      throw const ErrorApi.noAutenticado('Sesión no válida. Vuelve a ingresar');
    }
    final usuario = id == null ? null : _repos.usuarios.buscar(id);
    if (usuario == null || !usuario.activo) {
      throw const ErrorApi.noAutenticado('Usuario desactivado');
    }
    return usuario;
  }
}
