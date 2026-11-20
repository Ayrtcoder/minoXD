import 'package:mino_shared/mino_shared.dart';
import 'package:sqlite3/sqlite3.dart';

class RepositorioCategorias {
  RepositorioCategorias(this._db);
  final Database _db;

  static const _select = '''
    SELECT c.*, (SELECT COUNT(*) FROM productos p
                 WHERE p.categoria_id = c.id AND p.activo = 1) AS cantidad
    FROM categorias c''';

  Categoria _desdeFila(Row f) => Categoria(
        id: f['id'] as String,
        nombre: f['nombre'] as String,
        actualizadoEn: f['actualizado_en'] as String,
        cantidadProductos: f['cantidad'] as int? ?? 0,
      );

  List<Categoria> listar() => _db
      .select('$_select ORDER BY c.nombre COLLATE NOCASE')
      .map(_desdeFila)
      .toList();

  Categoria? buscar(String id) {
    final r = _db.select('$_select WHERE c.id = ?', [id]);
    return r.isEmpty ? null : _desdeFila(r.first);
  }

  Categoria? buscarPorNombre(String nombre) {
    final r = _db.select('$_select WHERE c.nombre = ? COLLATE NOCASE', [nombre.trim()]);
    return r.isEmpty ? null : _desdeFila(r.first);
  }

  void crear(Categoria c) => _db.execute(
        'INSERT INTO categorias (id, nombre, actualizado_en) VALUES (?, ?, ?)',
        [c.id, c.nombre, c.actualizadoEn],
      );

  void renombrar(String id, String nombre) => _db.execute(
        'UPDATE categorias SET nombre = ?, actualizado_en = ? WHERE id = ?',
        [nombre, ahoraIso(), id],
      );

  /// Productos (activos o no) que usan la categoría.
  int productosQueLaUsan(String id) => _db.select(
        'SELECT COUNT(*) n FROM productos WHERE categoria_id = ?',
        [id],
      ).first['n'] as int;

  void eliminar(String id) =>
      _db.execute('DELETE FROM categorias WHERE id = ?', [id]);
}
