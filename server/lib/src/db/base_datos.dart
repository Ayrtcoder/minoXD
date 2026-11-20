import 'dart:io';

import 'package:mino_shared/mino_shared.dart';
import 'package:sqlite3/sqlite3.dart';

import 'esquema.dart';

/// Envoltura sobre la base de datos SQLite del servidor.
class BaseDatos {
  BaseDatos._(this.db) {
    db.execute('PRAGMA foreign_keys = ON');
    // normalizar(texto): minúsculas y sin tildes, para buscar "lacteos" y
    // encontrar "Lácteos".
    db.createFunction(
      functionName: 'normalizar',
      argumentCount: const AllowedArgumentCount(1),
      deterministic: true,
      function: (args) => args[0] == null ? null : normalizarTexto('${args[0]}'),
    );
    aplicarMigraciones(db);
  }

  /// Abre (o crea) la base de datos en [ruta].
  factory BaseDatos.abrir(String ruta) {
    File(ruta).parent.createSync(recursive: true);
    final db = sqlite3.open(ruta);
    // WAL: lecturas y escrituras simultáneas sin bloquearse.
    db.execute('PRAGMA journal_mode = WAL');
    db.execute('PRAGMA busy_timeout = 5000');
    return BaseDatos._(db);
  }

  /// Base de datos temporal en memoria (para pruebas).
  factory BaseDatos.enMemoria() => BaseDatos._(sqlite3.openInMemory());

  final Database db;

  /// Ejecuta [accion] dentro de una transacción: o se guarda todo o nada.
  /// Si ya hay una transacción abierta, se une a ella.
  T transaccion<T>(T Function() accion) {
    if (!db.autocommit) return accion();
    db.execute('BEGIN IMMEDIATE');
    try {
      final resultado = accion();
      db.execute('COMMIT');
      return resultado;
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  void cerrar() => db.close();
}
