class Proveedor {
  const Proveedor({
    required this.id,
    required this.nombre,
    this.telefono,
    this.notas,
    required this.actualizadoEn,
  });

  final String id;
  final String nombre;
  final String? telefono;
  final String? notas;
  final String actualizadoEn;

  factory Proveedor.fromJson(Map<String, dynamic> j) => Proveedor(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        telefono: j['telefono'] as String?,
        notas: j['notas'] as String?,
        actualizadoEn: j['actualizadoEn'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'telefono': telefono,
        'notas': notas,
        'actualizadoEn': actualizadoEn,
      };
}
