import 'package:mino_shared/mino_shared.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../middleware/middleware.dart';
import '../servicios/servicios.dart';
import 'http.dart';

const _maximoCsv = 10 * 1024 * 1024;

/// Importación CSV (RF-30). El cuerpo son los bytes del archivo tal cual.
void rutasImportacion(Router r, Servicios s) {
  r.post(Rutas.importarPrevia, (Request p) async {
    exigir(p, Permiso.importarCsv);
    final bytes = await leerBytes(p, maximo: _maximoCsv);
    return respuestaJson(s.importacion.analizar(bytes).toJson());
  });

  r.post(Rutas.importarConfirmar, (Request p) async {
    final u = exigir(p, Permiso.importarCsv);
    final bytes = await leerBytes(p, maximo: _maximoCsv);
    return respuestaJson(s.importacion.importar(bytes, u).toJson());
  });
}
