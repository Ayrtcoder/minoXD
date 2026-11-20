import '../enums.dart';

/// Usuario del sistema. El PIN nunca viaja en este modelo.
class Usuario {
  const Usuario({
    required this.id,
    required this.nombre,
    required this.rol,
    this.activo = true,
    required this.actualizadoEn,
  });

  final String id;
  final String nombre;
  final Rol rol;
  final bool activo;
  final String actualizadoEn;

  factory Usuario.fromJson(Map<String, dynamic> j) => Usuario(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        rol: Rol.desdeCodigo(j['rol'] as String),
        activo: j['activo'] as bool? ?? true,
        actualizadoEn: j['actualizadoEn'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'rol': rol.codigo,
        'activo': activo,
        'actualizadoEn': actualizadoEn,
      };
}
