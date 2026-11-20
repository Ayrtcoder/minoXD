import 'package:mino_shared/mino_shared.dart';

import '../error_api.dart';
import '../repositorios/repositorios.dart';
import 'servicio_autenticacion.dart';

/// Gestión de usuarios (RF-27). Solo el administrador.
class ServicioUsuarios {
  ServicioUsuarios(this._repos, this._auth);
  final Repositorios _repos;
  final ServicioAutenticacion _auth;

  String _validarNombre(String? nombre, {String? exceptoId}) {
    final n = (nombre ?? '').trim();
    if (n.length < 2 || n.length > 40) {
      throw const ErrorApi.datosInvalidos('El nombre debe tener de 2 a 40 letras');
    }
    if (_repos.usuarios.existeNombre(n, exceptoId: exceptoId)) {
      throw ErrorApi.conflicto('Ya existe un usuario llamado "$n"');
    }
    return n;
  }

  Usuario crear({String? id, required String? nombre, required Rol rol, required String pin}) {
    final usuario = Usuario(
      id: id ?? nuevoId(),
      nombre: _validarNombre(nombre),
      rol: rol,
      actualizadoEn: ahoraIso(),
    );
    if (_repos.usuarios.buscar(usuario.id) != null) {
      throw const ErrorApi.conflicto('Ya existe un usuario con ese id');
    }
    _repos.usuarios.crear(usuario, _auth.hashPin(pin));
    return usuario;
  }

  Usuario actualizar(
    String id, {
    String? nombre,
    Rol? rol,
    bool? activo,
    String? pin,
  }) {
    final actual = _repos.usuarios.buscar(id);
    if (actual == null) throw const ErrorApi.noEncontrado('Usuario no encontrado');

    final nuevo = Usuario(
      id: id,
      nombre: nombre == null ? actual.nombre : _validarNombre(nombre, exceptoId: id),
      rol: rol ?? actual.rol,
      activo: activo ?? actual.activo,
      actualizadoEn: ahoraIso(),
    );

    final dejaDeSerAdminActivo = actual.rol == Rol.admin &&
        actual.activo &&
        (nuevo.rol != Rol.admin || !nuevo.activo);
    if (dejaDeSerAdminActivo && _repos.usuarios.contarAdminsActivos() <= 1) {
      throw const ErrorApi.conflicto(
          'Debe quedar al menos un administrador activo');
    }

    _repos.usuarios.actualizar(nuevo, nuevoPinHash: pin == null ? null : _auth.hashPin(pin));
    return nuevo;
  }
}
