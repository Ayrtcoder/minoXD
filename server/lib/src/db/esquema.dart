import 'package:sqlite3/sqlite3.dart';

/// Migraciones de la base de datos, en orden. Nunca se modifica una migración
/// ya publicada: los cambios nuevos van en una migración nueva al final.
///
/// La versión aplicada se guarda en `PRAGMA user_version`.
///
/// Convenciones (ver CLAUDE.md): ids UUID en texto, dinero en céntimos,
/// cantidades en milésimas, fechas ISO 8601 y `actualizado_en` en toda tabla.
const _migraciones = <String>[
  // v1 — Fase 1: usuarios, catálogo, lotes y movimientos.
  '''
  CREATE TABLE configuracion (
    clave          TEXT PRIMARY KEY,
    valor          TEXT NOT NULL,
    actualizado_en TEXT NOT NULL
  );

  CREATE TABLE usuarios (
    id             TEXT PRIMARY KEY,
    nombre         TEXT NOT NULL UNIQUE COLLATE NOCASE,
    pin_hash       TEXT NOT NULL,
    rol            TEXT NOT NULL CHECK (rol IN ('ADMIN', 'CAJERO', 'REPONEDOR')),
    activo         INTEGER NOT NULL DEFAULT 1,
    actualizado_en TEXT NOT NULL
  );

  CREATE TABLE categorias (
    id             TEXT PRIMARY KEY,
    nombre         TEXT NOT NULL UNIQUE COLLATE NOCASE,
    actualizado_en TEXT NOT NULL
  );

  CREATE TABLE proveedores (
    id             TEXT PRIMARY KEY,
    nombre         TEXT NOT NULL,
    telefono       TEXT,
    notas          TEXT,
    actualizado_en TEXT NOT NULL
  );

  CREATE TABLE productos (
    id              TEXT PRIMARY KEY,
    codigo_barras   TEXT UNIQUE,
    nombre          TEXT NOT NULL,
    nombre_busqueda TEXT NOT NULL,          -- minúsculas y sin tildes
    categoria_id    TEXT REFERENCES categorias(id),
    unidad          TEXT NOT NULL CHECK (unidad IN ('UNIDAD', 'KG', 'LITRO', 'PAQUETE')),
    precio_compra   INTEGER NOT NULL DEFAULT 0 CHECK (precio_compra >= 0),
    precio_venta    INTEGER NOT NULL DEFAULT 0 CHECK (precio_venta >= 0),
    stock_minimo    INTEGER NOT NULL DEFAULT 0 CHECK (stock_minimo >= 0),
    proveedor_id    TEXT REFERENCES proveedores(id),
    foto            TEXT,
    activo          INTEGER NOT NULL DEFAULT 1,
    actualizado_en  TEXT NOT NULL
  );
  CREATE INDEX idx_productos_nombre ON productos(nombre_busqueda);
  CREATE INDEX idx_productos_categoria ON productos(categoria_id);

  CREATE TABLE lotes (
    id                TEXT PRIMARY KEY,
    producto_id       TEXT NOT NULL REFERENCES productos(id),
    cantidad_inicial  INTEGER NOT NULL,
    cantidad_actual   INTEGER NOT NULL,
    fecha_vencimiento TEXT,                 -- AAAA-MM-DD o NULL si no vence
    precio_compra     INTEGER,
    proveedor_id      TEXT REFERENCES proveedores(id),
    fecha_ingreso     TEXT NOT NULL,
    actualizado_en    TEXT NOT NULL
  );
  CREATE INDEX idx_lotes_producto ON lotes(producto_id, cantidad_actual);
  CREATE INDEX idx_lotes_vencimiento ON lotes(fecha_vencimiento);

  CREATE TABLE movimientos (
    id             TEXT PRIMARY KEY,
    operacion_id   TEXT NOT NULL,           -- id de la solicitud (evita duplicados)
    producto_id    TEXT NOT NULL REFERENCES productos(id),
    lote_id        TEXT REFERENCES lotes(id),
    tipo           TEXT NOT NULL CHECK (tipo IN ('ENTRADA', 'VENTA', 'MERMA', 'AJUSTE', 'ANULACION')),
    cantidad       INTEGER NOT NULL,        -- con signo: + entra, - sale
    motivo         TEXT,
    usuario_id     TEXT NOT NULL REFERENCES usuarios(id),
    fecha          TEXT NOT NULL,
    actualizado_en TEXT NOT NULL
  );
  CREATE INDEX idx_movimientos_producto ON movimientos(producto_id, fecha);
  CREATE INDEX idx_movimientos_operacion ON movimientos(operacion_id);
  ''',
];

void aplicarMigraciones(Database db) {
  final actual = db.userVersion;
  for (var v = actual; v < _migraciones.length; v++) {
    db.execute('BEGIN');
    try {
      db.execute(_migraciones[v]);
      db.userVersion = v + 1;
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }
}
