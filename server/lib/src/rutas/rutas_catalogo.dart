import 'package:mino_shared/mino_shared.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../error_api.dart';
import '../lectura_json.dart';
import '../middleware/middleware.dart';
import '../servicios/servicios.dart';
import 'http.dart';

/// Categorías (RF-03) y proveedores (lista básica; la gestión completa es de la Fase 4).
void rutasCatalogo(Router r, Servicios s) {
  final cats = s.repos.categorias;

  String nombreCategoria(Map<String, dynamic> d, {String? exceptoId}) {
    final n = d.textoRequerido('nombre').replaceAll(RegExp(r'\s+'), ' ');
    if (n.length < 2 || n.length > 40) {
      throw const ErrorApi.datosInvalidos('El nombre debe tener de 2 a 40 letras');
    }
    final otra = cats.buscarPorNombre(n);
    if (otra != null && otra.id != exceptoId) {
      throw ErrorApi.conflicto('Ya existe la categoría "${otra.nombre}"');
    }
    return n;
  }

  r.get(Rutas.categorias, (Request p) {
    exigir(p, Permiso.verProductos);
    return respuestaJson([for (final c in cats.listar()) c.toJson()]);
  });

  r.post(Rutas.categorias, (Request p) async {
    exigir(p, Permiso.gestionarCategorias);
    final d = await leerJson(p);
    final c = Categoria(
      id: d.texto('id') ?? nuevoId(),
      nombre: nombreCategoria(d),
      actualizadoEn: ahoraIso(),
    );
    if (cats.buscar(c.id) != null) {
      throw const ErrorApi.conflicto('Ya existe una categoría con ese id');
    }
    cats.crear(c);
    return respuestaJson(cats.buscar(c.id)!.toJson(), estado: 201);
  });

  r.put('${Rutas.categorias}/<id>', (Request p, String id) async {
    exigir(p, Permiso.gestionarCategorias);
    if (cats.buscar(id) == null) throw const ErrorApi.noEncontrado('Categoría no encontrada');
    cats.renombrar(id, nombreCategoria(await leerJson(p), exceptoId: id));
    return respuestaJson(cats.buscar(id)!.toJson());
  });

  r.delete('${Rutas.categorias}/<id>', (Request p, String id) {
    exigir(p, Permiso.gestionarCategorias);
    if (cats.buscar(id) == null) throw const ErrorApi.noEncontrado('Categoría no encontrada');
    final enUso = cats.productosQueLaUsan(id);
    if (enUso > 0) {
      throw ErrorApi.conflicto(
          'No se puede borrar: la usan $enUso producto(s). Cámbialos de categoría primero');
    }
    cats.eliminar(id);
    return respuestaJson({'eliminada': id});
  });

  r.get(Rutas.proveedores, (Request p) {
    exigir(p, Permiso.verProductos);
    return respuestaJson([for (final x in s.repos.proveedores.listar()) x.toJson()]);
  });

  r.post(Rutas.proveedores, (Request p) async {
    exigir(p, Permiso.gestionarProveedores);
    final d = await leerJson(p);
    final prov = Proveedor(
      id: d.texto('id') ?? nuevoId(),
      nombre: d.textoRequerido('nombre'),
      telefono: d.texto('telefono')?.trim(),
      notas: d.texto('notas')?.trim(),
      actualizadoEn: ahoraIso(),
    );
    s.repos.proveedores.crear(prov);
    return respuestaJson(prov.toJson(), estado: 201);
  });
}
