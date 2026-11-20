/// Lote de un producto: uno por cada entrada de mercadería (RF-10).
class Lote {
  const Lote({
    required this.id,
    required this.productoId,
    required this.cantidadInicial,
    required this.cantidadActual,
    this.fechaVencimiento,
    this.precioCompra,
    this.proveedorId,
    required this.fechaIngreso,
    required this.actualizadoEn,
  });

  final String id;
  final String productoId;

  /// En milésimas.
  final int cantidadInicial;

  /// En milésimas.
  final int cantidadActual;

  /// "AAAA-MM-DD" o `null` si el producto no vence.
  final String? fechaVencimiento;

  /// En céntimos. `null` si no se registró o si quien consulta no puede ver costos.
  final int? precioCompra;
  final String? proveedorId;
  final String fechaIngreso;
  final String actualizadoEn;

  factory Lote.fromJson(Map<String, dynamic> j) => Lote(
        id: j['id'] as String,
        productoId: j['productoId'] as String,
        cantidadInicial: j['cantidadInicial'] as int,
        cantidadActual: j['cantidadActual'] as int,
        fechaVencimiento: j['fechaVencimiento'] as String?,
        precioCompra: j['precioCompra'] as int?,
        proveedorId: j['proveedorId'] as String?,
        fechaIngreso: j['fechaIngreso'] as String,
        actualizadoEn: j['actualizadoEn'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'productoId': productoId,
        'cantidadInicial': cantidadInicial,
        'cantidadActual': cantidadActual,
        'fechaVencimiento': fechaVencimiento,
        'precioCompra': precioCompra,
        'proveedorId': proveedorId,
        'fechaIngreso': fechaIngreso,
        'actualizadoEn': actualizadoEn,
      };
}
