import 'package:mino_shared/mino_shared.dart';
import 'package:sqlite3/sqlite3.dart';

/// Lotes y movimientos de stock.
class RepositorioInventario {
  RepositorioInventario(this._db);
  final Database _db;

  // ---------------------------------------------------------------- Lotes

  Lote _loteDesdeFila(Row f) => Lote(
        id: f['id'] as String,
        productoId: f['producto_id'] as String,
        cantidadInicial: f['cantidad_inicial'] as int,
        cantidadActual: f['cantidad_actual'] as int,
        fechaVencimiento: f['fecha_vencimiento'] as String?,
        precioCompra: f['precio_compra'] as int?,
        proveedorId: f['proveedor_id'] as String?,
        fechaIngreso: f['fecha_ingreso'] as String,
        actualizadoEn: f['actualizado_en'] as String,
      );

  /// Orden FEFO: primero el que vence antes; los que no vencen, al final;
  /// a igual vencimiento, el que entró primero.
  static const _ordenFefo =
      'fecha_vencimiento IS NULL, fecha_vencimiento, fecha_ingreso, id';

  Lote? buscarLote(String id) {
    final r = _db.select('SELECT * FROM lotes WHERE id = ?', [id]);
    return r.isEmpty ? null : _loteDesdeFila(r.first);
  }

  /// Lotes de un producto que todavía tienen stock (o lo tienen negativo).
  List<Lote> lotesConStock(String productoId) => _db
      .select(
        'SELECT * FROM lotes WHERE producto_id = ? AND cantidad_actual != 0 '
        'ORDER BY $_ordenFefo',
        [productoId],
      )
      .map(_loteDesdeFila)
      .toList();

  int stock(String productoId) => _db.select(
        'SELECT COALESCE(SUM(cantidad_actual), 0) s FROM lotes WHERE producto_id = ?',
        [productoId],
      ).first['s'] as int;

  void crearLote(Lote l) => _db.execute(
        '''INSERT INTO lotes (id, producto_id, cantidad_inicial, cantidad_actual,
             fecha_vencimiento, precio_compra, proveedor_id, fecha_ingreso,
             actualizado_en)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          l.id, l.productoId, l.cantidadInicial, l.cantidadActual,
          l.fechaVencimiento, l.precioCompra, l.proveedorId, l.fechaIngreso,
          l.actualizadoEn,
        ],
      );

  void cambiarCantidadLote(String loteId, int diferencia) => _db.execute(
        'UPDATE lotes SET cantidad_actual = cantidad_actual + ?, actualizado_en = ? '
        'WHERE id = ?',
        [diferencia, ahoraIso(), loteId],
      );

  // ----------------------------------------------------------- Movimientos

  Movimiento _movDesdeFila(Row f) => Movimiento(
        id: f['id'] as String,
        productoId: f['producto_id'] as String,
        loteId: f['lote_id'] as String?,
        tipo: TipoMovimiento.desdeCodigo(f['tipo'] as String),
        cantidad: f['cantidad'] as int,
        motivo: f['motivo'] as String?,
        usuarioId: f['usuario_id'] as String,
        usuarioNombre: f['usuario_nombre'] as String?,
        fecha: f['fecha'] as String,
      );

  static const _selectMov = '''
    SELECT m.*, u.nombre AS usuario_nombre
    FROM movimientos m LEFT JOIN usuarios u ON u.id = m.usuario_id''';

  List<Movimiento> movimientosDeOperacion(String operacionId) => _db
      .select('$_selectMov WHERE m.operacion_id = ? ORDER BY m.rowid', [operacionId])
      .map(_movDesdeFila)
      .toList();

  /// Historial de un producto, del más reciente al más antiguo (RF-13).
  List<Movimiento> historial(String productoId, {int limite = 100}) => _db
      .select(
        '$_selectMov WHERE m.producto_id = ? ORDER BY m.fecha DESC, m.rowid DESC LIMIT ?',
        [productoId, limite],
      )
      .map(_movDesdeFila)
      .toList();

  void crearMovimiento(Movimiento m, {required String operacionId}) => _db.execute(
        '''INSERT INTO movimientos (id, operacion_id, producto_id, lote_id, tipo,
             cantidad, motivo, usuario_id, fecha, actualizado_en)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          m.id, operacionId, m.productoId, m.loteId, m.tipo.codigo, m.cantidad,
          m.motivo, m.usuarioId, m.fecha, m.fecha,
        ],
      );
}
