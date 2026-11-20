import '../dinero.dart';
import '../enums.dart';

/// Producto del minimarket (RF-01).
///
/// Precios en céntimos y cantidades en milésimas. `precioCompra` llega como
/// `null` a quien no tiene permiso para ver costos.
class Producto {
  const Producto({
    required this.id,
    this.codigoBarras,
    required this.nombre,
    this.categoriaId,
    this.categoriaNombre,
    this.unidad = Unidad.unidad,
    this.precioCompra,
    required this.precioVenta,
    this.stockMinimo = 0,
    this.proveedorId,
    this.foto,
    this.activo = true,
    required this.actualizadoEn,
    this.stock = 0,
    this.proximoVencimiento,
  });

  final String id;
  final String? codigoBarras;
  final String nombre;
  final String? categoriaId;
  final Unidad unidad;
  final int? precioCompra;
  final int precioVenta;
  final int stockMinimo;
  final String? proveedorId;

  /// Nombre del archivo de la foto en el servidor (se pide en /api/fotos/...).
  final String? foto;
  final bool activo;
  final String actualizadoEn;

  // --- Calculados por el servidor (no se guardan en la tabla productos) ---

  final String? categoriaNombre;

  /// Suma de `cantidadActual` de los lotes, en milésimas.
  final int stock;

  /// Vencimiento más cercano entre los lotes con stock ("AAAA-MM-DD").
  final String? proximoVencimiento;

  bool get stockBajo => stock <= stockMinimo;
  bool get sinPrecio => precioVenta <= 0;

  /// Margen de ganancia (RF-04). `null` si no se conoce el precio de compra.
  ({int centimos, double? porcentaje})? get margen => precioCompra == null
      ? null
      : calcularMargen(precioCompra: precioCompra!, precioVenta: precioVenta);

  factory Producto.fromJson(Map<String, dynamic> j) => Producto(
        id: j['id'] as String,
        codigoBarras: j['codigoBarras'] as String?,
        nombre: j['nombre'] as String,
        categoriaId: j['categoriaId'] as String?,
        categoriaNombre: j['categoriaNombre'] as String?,
        unidad: Unidad.desdeCodigo(j['unidad'] as String? ?? 'UNIDAD'),
        precioCompra: j['precioCompra'] as int?,
        precioVenta: j['precioVenta'] as int? ?? 0,
        stockMinimo: j['stockMinimo'] as int? ?? 0,
        proveedorId: j['proveedorId'] as String?,
        foto: j['foto'] as String?,
        activo: j['activo'] as bool? ?? true,
        actualizadoEn: j['actualizadoEn'] as String? ?? '',
        stock: j['stock'] as int? ?? 0,
        proximoVencimiento: j['proximoVencimiento'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'codigoBarras': codigoBarras,
        'nombre': nombre,
        'categoriaId': categoriaId,
        'categoriaNombre': categoriaNombre,
        'unidad': unidad.codigo,
        'precioCompra': precioCompra,
        'precioVenta': precioVenta,
        'stockMinimo': stockMinimo,
        'proveedorId': proveedorId,
        'foto': foto,
        'activo': activo,
        'actualizadoEn': actualizadoEn,
        'stock': stock,
        'proximoVencimiento': proximoVencimiento,
      };
}
