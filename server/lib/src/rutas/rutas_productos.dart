import 'package:mino_shared/mino_shared.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../error_api.dart';
import '../middleware/middleware.dart';
import '../repositorios/repositorios.dart';
import '../servicios/servicios.dart';
import 'http.dart';

/// Productos (RF-01 a RF-08, RF-13).
void rutasProductos(Router r, Servicios s) {
  Map<String, dynamic> vista(Producto p, Usuario u) =>
      ServicioProductos.vistaPara(p, u).toJson();

  // Lista con búsqueda y filtros (RF-02).
  r.get(Rutas.productos, (Request p) {
    final u = exigir(p, Permiso.verProductos);
    final q = p.url.queryParameters;
    final filtro = FiltroProductos.values.firstWhere(
      (f) => f.codigo == q['filtro'],
      orElse: () => FiltroProductos.todos,
    );
    final dias = s.repos.configuracion.leerEntero(ClavesConfig.diasAlertaVencimiento);
    final resultado = s.repos.productos.listar(
      texto: q['texto'] ?? '',
      categoriaId: (q['categoriaId'] ?? '').isEmpty ? null : q['categoriaId'],
      filtro: filtro,
      hastaFecha: fechaATexto(DateTime.now().add(Duration(days: dias))),
      incluirInactivos: q['inactivos'] == '1' && u.rol == Rol.admin,
      limite: parametroEntero(p, 'limite', 50, min: 1, max: 500),
      desde: parametroEntero(p, 'desde', 0),
    );
    return respuestaJson({
      'productos': [for (final x in resultado.productos) vista(x, u)],
      'total': resultado.total,
      'diasAlertaVencimiento': dias,
    });
  });

  // Buscar por código escaneado (RF-07, RF-08). 404 si no existe.
  r.get('${Rutas.productoPorCodigo}/<codigo>', (Request p, String codigo) {
    final u = exigir(p, Permiso.verProductos);
    final prod = s.repos.productos.buscarPorCodigo(Uri.decodeComponent(codigo).trim());
    if (prod == null) {
      throw ErrorApi.noEncontrado('No hay ningún producto con el código $codigo');
    }
    return respuestaJson(vista(prod, u));
  });

  r.post(Rutas.codigoInterno, (Request p) {
    exigir(p, Permiso.crearProducto);
    return respuestaJson({'codigo': s.productos.generarCodigoInterno()});
  });

  // Detalle: datos + lotes con stock (RF-10).
  r.get('${Rutas.productos}/<id>', (Request p, String id) {
    final u = exigir(p, Permiso.verProductos);
    final prod = s.productos.obtener(id);
    return respuestaJson({
      'producto': vista(prod, u),
      'lotes': [
        for (final l in s.repos.inventario.lotesConStock(id))
          ServicioProductos.loteVistaPara(l, u).toJson(),
      ],
    });
  });

  // Historial de movimientos (RF-13).
  r.get('${Rutas.productos}/<id>/movimientos', (Request p, String id) {
    exigir(p, Permiso.verProductos);
    s.productos.obtener(id);
    final limite = parametroEntero(p, 'limite', 100, min: 1, max: 1000);
    return respuestaJson([
      for (final m in s.repos.inventario.historial(id, limite: limite)) m.toJson(),
    ]);
  });

  r.post(Rutas.productos, (Request p) async {
    final u = exigir(p, Permiso.crearProducto);
    final prod = s.productos.crear(await leerJson(p), u);
    return respuestaJson(vista(prod, u), estado: 201);
  });

  r.put('${Rutas.productos}/<id>', (Request p, String id) async {
    final u = exigir(p, Permiso.editarProducto);
    final prod = s.productos.actualizar(id, await leerJson(p), u);
    return respuestaJson(vista(prod, u));
  });

  // Foto (RF-01): el cuerpo son los bytes de la imagen JPG o PNG.
  r.put('${Rutas.productos}/<id>/foto', (Request p, String id) async {
    final u = exigir(p, Permiso.editarProducto);
    final bytes = await leerBytes(p, maximo: ServicioProductos.tamanoMaximoFoto);
    return respuestaJson(vista(s.productos.guardarFoto(id, bytes), u));
  });

  r.get('${Rutas.fotos}/<archivo>', (Request p, String archivo) {
    exigir(p, Permiso.verProductos);
    final f = s.productos.archivoFoto(archivo);
    if (f == null) throw const ErrorApi.noEncontrado('Foto no encontrada');
    return Response.ok(
      f.openRead(),
      headers: {
        'content-type': archivo.endsWith('.png') ? 'image/png' : 'image/jpeg',
        // El nombre cambia con cada foto nueva, así que se puede guardar en caché.
        'cache-control': 'private, max-age=31536000, immutable',
      },
    );
  });
}
