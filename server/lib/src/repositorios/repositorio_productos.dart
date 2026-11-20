import 'package:mino_shared/mino_shared.dart';
import 'package:sqlite3/sqlite3.dart';

/// Productos con su stock calculado (suma de lotes) y su próximo vencimiento.
class RepositorioProductos {
  RepositorioProductos(this._db);
  final Database _db;

  /// El stock nunca se guarda en `productos`: se calcula de los lotes.
  static const _vista = '''
    SELECT p.*,
      c.nombre AS categoria_nombre,
      COALESCE((SELECT SUM(l.cantidad_actual) FROM lotes l
                WHERE l.producto_id = p.id), 0) AS stock,
      (SELECT MIN(l.fecha_vencimiento) FROM lotes l
       WHERE l.producto_id = p.id AND l.cantidad_actual > 0
         AND l.fecha_vencimiento IS NOT NULL) AS proximo_vencimiento
    FROM productos p
    LEFT JOIN categorias c ON c.id = p.categoria_id''';

  Producto _desdeFila(Row f) => Producto(
        id: f['id'] as String,
        codigoBarras: f['codigo_barras'] as String?,
        nombre: f['nombre'] as String,
        categoriaId: f['categoria_id'] as String?,
        categoriaNombre: f['categoria_nombre'] as String?,
        unidad: Unidad.desdeCodigo(f['unidad'] as String),
        precioCompra: f['precio_compra'] as int,
        precioVenta: f['precio_venta'] as int,
        stockMinimo: f['stock_minimo'] as int,
        proveedorId: f['proveedor_id'] as String?,
        foto: f['foto'] as String?,
        activo: f['activo'] == 1,
        actualizadoEn: f['actualizado_en'] as String,
        stock: f['stock'] as int,
        proximoVencimiento: f['proximo_vencimiento'] as String?,
      );

  Producto? buscar(String id) {
    final r = _db.select('SELECT * FROM ($_vista) WHERE id = ?', [id]);
    return r.isEmpty ? null : _desdeFila(r.first);
  }

  Producto? buscarPorCodigo(String codigo) {
    final r = _db.select('SELECT * FROM ($_vista) WHERE codigo_barras = ?', [codigo]);
    return r.isEmpty ? null : _desdeFila(r.first);
  }

  /// Búsqueda y filtros (RF-02). Devuelve una página y el total de resultados.
  ///
  /// [texto] busca cada palabra en el nombre o la categoría (sin importar tildes
  /// ni mayúsculas) o el código de barras exacto. [hastaFecha] es el límite para
  /// el filtro "por vencer" (incluye los ya vencidos).
  ({List<Producto> productos, int total}) listar({
    String texto = '',
    String? categoriaId,
    FiltroProductos filtro = FiltroProductos.todos,
    required String hastaFecha,
    bool incluirInactivos = false,
    int limite = 50,
    int desde = 0,
  }) {
    final condiciones = <String>[];
    final parametros = <Object?>[];

    if (!incluirInactivos) condiciones.add('activo = 1');
    if (categoriaId != null) {
      condiciones.add('categoria_id = ?');
      parametros.add(categoriaId);
    }
    final palabras = normalizarTexto(texto).split(' ').where((p) => p.isNotEmpty);
    if (palabras.isNotEmpty) {
      final porPalabra = <String>[];
      for (final p in palabras) {
        porPalabra.add("(nombre_busqueda LIKE ? ESCAPE '\\' OR "
            "normalizar(categoria_nombre) LIKE ? ESCAPE '\\')");
        final patron = '%${p.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_')}%';
        parametros.addAll([patron, patron]);
      }
      condiciones.add('((${porPalabra.join(' AND ')}) OR codigo_barras = ?)');
      parametros.add(texto.trim());
    }
    switch (filtro) {
      case FiltroProductos.todos:
        break;
      case FiltroProductos.stockBajo:
        condiciones.add('stock <= stock_minimo');
      case FiltroProductos.porVencer:
        condiciones.add('proximo_vencimiento IS NOT NULL AND proximo_vencimiento <= ?');
        parametros.add(hastaFecha);
    }

    final donde = condiciones.isEmpty ? '' : 'WHERE ${condiciones.join(' AND ')}';
    final orden = filtro == FiltroProductos.porVencer
        ? 'proximo_vencimiento, nombre_busqueda'
        : 'nombre_busqueda';

    final total = _db.select(
      'SELECT COUNT(*) n FROM ($_vista) $donde',
      parametros,
    ).first['n'] as int;
    final filas = _db.select(
      'SELECT * FROM ($_vista) $donde ORDER BY $orden LIMIT ? OFFSET ?',
      [...parametros, limite, desde],
    );
    return (productos: filas.map(_desdeFila).toList(), total: total);
  }

  bool existeCodigo(String codigo, {String? exceptoId}) => _db.select(
        'SELECT 1 FROM productos WHERE codigo_barras = ? AND id != ?',
        [codigo, exceptoId ?? ''],
      ).isNotEmpty;

  void crear(Producto p) => _db.execute(
        '''INSERT INTO productos (id, codigo_barras, nombre, nombre_busqueda,
             categoria_id, unidad, precio_compra, precio_venta, stock_minimo,
             proveedor_id, foto, activo, actualizado_en)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)''',
        [
          p.id, p.codigoBarras, p.nombre, normalizarTexto(p.nombre),
          p.categoriaId, p.unidad.codigo, p.precioCompra ?? 0, p.precioVenta,
          p.stockMinimo, p.proveedorId, p.foto, p.activo ? 1 : 0, p.actualizadoEn,
        ],
      );

  void actualizar(Producto p) => _db.execute(
        '''UPDATE productos SET codigo_barras = ?, nombre = ?, nombre_busqueda = ?,
             categoria_id = ?, unidad = ?, precio_compra = ?, precio_venta = ?,
             stock_minimo = ?, proveedor_id = ?, foto = ?, activo = ?,
             actualizado_en = ?
           WHERE id = ?''',
        [
          p.codigoBarras, p.nombre, normalizarTexto(p.nombre), p.categoriaId,
          p.unidad.codigo, p.precioCompra ?? 0, p.precioVenta, p.stockMinimo,
          p.proveedorId, p.foto, p.activo ? 1 : 0, p.actualizadoEn, p.id,
        ],
      );

  void actualizarPrecioCompra(String id, int precioCompra) => _db.execute(
        'UPDATE productos SET precio_compra = ?, actualizado_en = ? WHERE id = ?',
        [precioCompra, ahoraIso(), id],
      );
}
