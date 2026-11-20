import 'package:mino_shared/mino_shared.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../error_api.dart';
import '../lectura_json.dart';
import '../middleware/middleware.dart';
import '../servicios/servicios.dart';
import 'http.dart';

Rol? _rol(Map<String, dynamic> datos) {
  final codigo = datos.texto('rol');
  if (codigo == null) return null;
  try {
    return Rol.desdeCodigo(codigo);
  } on FormatException {
    throw ErrorApi.datosInvalidos('Rol no válido: $codigo');
  }
}

/// Gestión de usuarios (RF-27): solo el administrador.
void rutasUsuarios(Router r, Servicios s) {
  r.get(Rutas.usuarios, (Request peticion) {
    exigir(peticion, Permiso.gestionarUsuarios);
    return respuestaJson([for (final u in s.repos.usuarios.listar()) u.toJson()]);
  });

  r.post(Rutas.usuarios, (Request peticion) async {
    exigir(peticion, Permiso.gestionarUsuarios);
    final d = await leerJson(peticion);
    final u = s.usuarios.crear(
      id: d.texto('id'),
      nombre: d.texto('nombre'),
      rol: _rol(d) ?? (throw const ErrorApi.datosInvalidos('Falta el rol')),
      pin: d.textoRequerido('pin'),
    );
    return respuestaJson(u.toJson(), estado: 201);
  });

  r.put('${Rutas.usuarios}/<id>', (Request peticion, String id) async {
    exigir(peticion, Permiso.gestionarUsuarios);
    final d = await leerJson(peticion);
    final pin = d.texto('pin')?.trim();
    final u = s.usuarios.actualizar(
      id,
      nombre: d.texto('nombre'),
      rol: _rol(d),
      activo: d.booleano('activo'),
      pin: pin == null || pin.isEmpty ? null : pin,
    );
    return respuestaJson(u.toJson());
  });
}
