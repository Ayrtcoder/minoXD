import 'package:mino_shared/mino_shared.dart';
import 'package:sqlite3/sqlite3.dart';

class RepositorioUsuarios {
  RepositorioUsuarios(this._db);
  final Database _db;

  Usuario _desdeFila(Row f) => Usuario(
        id: f['id'] as String,
        nombre: f['nombre'] as String,
        rol: Rol.desdeCodigo(f['rol'] as String),
        activo: f['activo'] == 1,
        actualizadoEn: f['actualizado_en'] as String,
      );

  List<Usuario> listar({bool soloActivos = false}) => _db
      .select(
        'SELECT * FROM usuarios ${soloActivos ? 'WHERE activo = 1' : ''} '
        'ORDER BY nombre COLLATE NOCASE',
      )
      .map(_desdeFila)
      .toList();

  Usuario? buscar(String id) {
    final r = _db.select('SELECT * FROM usuarios WHERE id = ?', [id]);
    return r.isEmpty ? null : _desdeFila(r.first);
  }

  String? pinHash(String id) {
    final r = _db.select('SELECT pin_hash FROM usuarios WHERE id = ?', [id]);
    return r.isEmpty ? null : r.first['pin_hash'] as String;
  }

  bool existeNombre(String nombre, {String? exceptoId}) => _db.select(
        'SELECT 1 FROM usuarios WHERE nombre = ? COLLATE NOCASE AND id != ?',
        [nombre, exceptoId ?? ''],
      ).isNotEmpty;

  int contarAdminsActivos() => _db.select(
        "SELECT COUNT(*) n FROM usuarios WHERE rol = 'ADMIN' AND activo = 1",
      ).first['n'] as int;

  int contar() => _db.select('SELECT COUNT(*) n FROM usuarios').first['n'] as int;

  void crear(Usuario u, String pinHash) => _db.execute(
        'INSERT INTO usuarios (id, nombre, pin_hash, rol, activo, actualizado_en) '
        'VALUES (?, ?, ?, ?, ?, ?)',
        [u.id, u.nombre, pinHash, u.rol.codigo, u.activo ? 1 : 0, u.actualizadoEn],
      );

  void actualizar(Usuario u, {String? nuevoPinHash}) {
    _db.execute(
      'UPDATE usuarios SET nombre = ?, rol = ?, activo = ?, actualizado_en = ? '
      'WHERE id = ?',
      [u.nombre, u.rol.codigo, u.activo ? 1 : 0, u.actualizadoEn, u.id],
    );
    if (nuevoPinHash != null) {
      _db.execute('UPDATE usuarios SET pin_hash = ? WHERE id = ?', [nuevoPinHash, u.id]);
    }
  }
}
