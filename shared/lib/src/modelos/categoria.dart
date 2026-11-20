class Categoria {
  const Categoria({
    required this.id,
    required this.nombre,
    required this.actualizadoEn,
    this.cantidadProductos = 0,
  });

  final String id;
  final String nombre;
  final String actualizadoEn;

  /// Productos activos en la categoría (calculado por el servidor).
  final int cantidadProductos;

  factory Categoria.fromJson(Map<String, dynamic> j) => Categoria(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        actualizadoEn: j['actualizadoEn'] as String? ?? '',
        cantidadProductos: j['cantidadProductos'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'actualizadoEn': actualizadoEn,
        'cantidadProductos': cantidadProductos,
      };
}
