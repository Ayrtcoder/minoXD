import 'package:mino_shared/mino_shared.dart';
import 'package:sqlite3/sqlite3.dart';

/// Proveedores. En la Fase 1 solo se listan y crean (para entradas de
/// mercadería); la gestión completa (RF-28) es de la Fase 4.
class RepositorioProveedores {
  RepositorioProveedores(this._db);
  final Database _db;

  Proveedor _desdeFila(Row f) => Proveedor(
        id: f['id'] as String,
        nombre: f['nombre'] as String,
        telefono: f['telefono'] as String?,
        notas: f['notas'] as String?,
        actualizadoEn: f['actualizado_en'] as String,
      );

  List<Proveedor> listar() => _db
      .select('SELECT * FROM proveedores ORDER BY nombre COLLATE NOCASE')
      .map(_desdeFila)
      .toList();

  Proveedor? buscar(String id) {
    final r = _db.select('SELECT * FROM proveedores WHERE id = ?', [id]);
    return r.isEmpty ? null : _desdeFila(r.first);
  }

  void crear(Proveedor p) => _db.execute(
        'INSERT INTO proveedores (id, nombre, telefono, notas, actualizado_en) '
        'VALUES (?, ?, ?, ?, ?)',
        [p.id, p.nombre, p.telefono, p.notas, p.actualizadoEn],
      );
}
