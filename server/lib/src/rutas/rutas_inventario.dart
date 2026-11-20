import 'package:mino_shared/mino_shared.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../lectura_json.dart';
import '../middleware/middleware.dart';
import '../servicios/servicios.dart';
import 'http.dart';

/// Entradas de mercadería, mermas y ajustes (RF-10 a RF-12).
void rutasInventario(Router r, Servicios s) {
  Map<String, dynamic> producto(String id, Usuario u) =>
      ServicioProductos.vistaPara(s.productos.obtener(id), u).toJson();

  r.post(Rutas.entradas, (Request p) async {
    final u = exigir(p, Permiso.registrarEntrada);
    final d = await leerJson(p);
    final sol = leerSolicitud(() => SolicitudEntrada.fromJson(d));
    final lote = s.stock.registrarEntrada(sol, u);
    return respuestaJson({
      'lote': ServicioProductos.loteVistaPara(lote, u).toJson(),
      'producto': producto(sol.productoId, u),
    }, estado: 201);
  });

  r.post(Rutas.mermas, (Request p) async {
    final u = exigir(p, Permiso.registrarMermaYAjuste);
    final d = await leerJson(p);
    final sol = leerSolicitud(() => SolicitudMerma.fromJson(d));
    final movs = s.stock.registrarMerma(sol, u);
    return respuestaJson({
      'movimientos': [for (final m in movs) m.toJson()],
      'producto': producto(sol.productoId, u),
    }, estado: 201);
  });

  r.post(Rutas.ajustes, (Request p) async {
    final u = exigir(p, Permiso.registrarMermaYAjuste);
    final d = await leerJson(p);
    final sol = leerSolicitud(() => SolicitudAjuste.fromJson(d));
    final movs = s.stock.registrarAjuste(sol, u);
    return respuestaJson({
      'movimientos': [for (final m in movs) m.toJson()],
      'producto': producto(sol.productoId, u),
    }, estado: 201);
  });
}
