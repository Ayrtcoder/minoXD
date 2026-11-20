import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'middleware/middleware.dart';
import 'rutas/http.dart';
import 'rutas/rutas_catalogo.dart';
import 'rutas/rutas_importacion.dart';
import 'rutas/rutas_inventario.dart';
import 'rutas/rutas_productos.dart';
import 'rutas/rutas_sesion.dart';
import 'rutas/rutas_usuarios.dart';
import 'servicios/servicios.dart';

/// Arma el manejador HTTP completo: errores → registro → autenticación → rutas.
Handler crearManejador(Servicios s, {bool registrarPeticiones = false}) {
  final router = Router(
    notFoundHandler: (_) => respuestaJson({'error': 'Ruta no encontrada'}, estado: 404),
  );
  rutasSesion(router, s);
  rutasUsuarios(router, s);
  rutasCatalogo(router, s);
  rutasProductos(router, s);
  rutasInventario(router, s);
  rutasImportacion(router, s);

  var tuberia = const Pipeline();
  if (registrarPeticiones) tuberia = tuberia.addMiddleware(logRequests());
  return tuberia
      .addMiddleware(manejarErrores())
      .addMiddleware(autenticar(s.auth))
      .addHandler(router.call);
}
