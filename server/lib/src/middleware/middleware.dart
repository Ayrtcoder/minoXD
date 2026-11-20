import 'dart:io';

import 'package:mino_shared/mino_shared.dart';
import 'package:shelf/shelf.dart';

import '../error_api.dart';
import '../rutas/http.dart';
import '../servicios/servicio_autenticacion.dart';

/// Convierte cualquier error en una respuesta JSON `{"error": "..."}`.
Middleware manejarErrores() => (interno) => (peticion) async {
      try {
        return await interno(peticion);
      } on ErrorApi catch (e) {
        return respuestaJson({'error': e.mensaje}, estado: e.codigoHttp);
      } catch (e, pila) {
        stderr.writeln('ERROR en ${peticion.method} /${peticion.url}: $e\n$pila');
        return respuestaJson({'error': 'Error interno del servidor'}, estado: 500);
      }
    };

const _rutasPublicas = {Rutas.salud, Rutas.usuariosLogin, Rutas.login};

/// Exige un token válido en todas las rutas `/api/` salvo las públicas, y
/// deja el usuario en el contexto de la petición.
Middleware autenticar(ServicioAutenticacion auth) => (interno) => (peticion) {
      final ruta = '/${peticion.url.path}';
      if (!ruta.startsWith('/api/') || _rutasPublicas.contains(ruta)) {
        return interno(peticion);
      }
      final cabecera = peticion.headers[HttpHeaders.authorizationHeader];
      if (cabecera == null || !cabecera.startsWith('Bearer ')) {
        throw const ErrorApi.noAutenticado('Inicia sesión para continuar');
      }
      final usuario = auth.verificarToken(cabecera.substring(7));
      return interno(peticion.change(context: {'usuario': usuario}));
    };

/// Usuario que hizo la petición (ya autenticado).
Usuario usuarioDe(Request peticion) => peticion.context['usuario'] as Usuario;

/// Valida el permiso **en el servidor** (no basta con ocultar el botón en la app).
Usuario exigir(Request peticion, Permiso permiso) {
  final u = usuarioDe(peticion);
  if (!u.rol.puede(permiso)) throw const ErrorApi.sinPermiso();
  return u;
}
