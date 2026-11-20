import 'package:mino_shared/mino_shared.dart';
import 'package:shelf_router/shelf_router.dart';

import '../lectura_json.dart';
import '../middleware/middleware.dart';
import '../repositorios/repositorios.dart';
import '../servicios/servicios.dart';
import 'http.dart';

const versionServidor = '0.1.0';

void rutasSesion(Router r, Servicios s) {
  // Para que la app confirme que encontró un servidor Mino.
  r.get(Rutas.salud, (_) => respuestaJson({
        'app': identificadorApp,
        'version': versionServidor,
        'tienda': s.repos.configuracion.leer(ClavesConfig.nombreTienda),
        'hora': ahoraIso(),
      }));

  // Lista para la pantalla de inicio de sesión (solo nombre y rol).
  r.get(Rutas.usuariosLogin, (_) => respuestaJson([
        for (final u in s.repos.usuarios.listar(soloActivos: true))
          {'id': u.id, 'nombre': u.nombre, 'rol': u.rol.codigo},
      ]));

  r.post(Rutas.login, (peticion) async {
    final datos = await leerJson(peticion);
    final sesion = s.auth.iniciarSesion(
      datos.textoRequerido('usuarioId'),
      datos.textoRequerido('pin'),
    );
    return respuestaJson({'token': sesion.token, 'usuario': sesion.usuario.toJson()});
  });

  r.get(Rutas.yo, (peticion) => respuestaJson(usuarioDe(peticion).toJson()));
}
