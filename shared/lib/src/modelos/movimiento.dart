import '../enums.dart';

/// Un cambio de stock: quién, qué, cuánto y cuándo (RF-13).
class Movimiento {
  const Movimiento({
    required this.id,
    required this.productoId,
    this.loteId,
    required this.tipo,
    required this.cantidad,
    this.motivo,
    required this.usuarioId,
    this.usuarioNombre,
    required this.fecha,
  });

  final String id;
  final String productoId;
  final String? loteId;
  final TipoMovimiento tipo;

  /// En milésimas, con signo: positivo si entra stock, negativo si sale.
  final int cantidad;
  final String? motivo;
  final String usuarioId;

  /// Calculado por el servidor para mostrar el historial.
  final String? usuarioNombre;

  /// ISO 8601 UTC.
  final String fecha;

  factory Movimiento.fromJson(Map<String, dynamic> j) => Movimiento(
        id: j['id'] as String,
        productoId: j['productoId'] as String,
        loteId: j['loteId'] as String?,
        tipo: TipoMovimiento.desdeCodigo(j['tipo'] as String),
        cantidad: j['cantidad'] as int,
        motivo: j['motivo'] as String?,
        usuarioId: j['usuarioId'] as String,
        usuarioNombre: j['usuarioNombre'] as String?,
        fecha: j['fecha'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'productoId': productoId,
        'loteId': loteId,
        'tipo': tipo.codigo,
        'cantidad': cantidad,
        'motivo': motivo,
        'usuarioId': usuarioId,
        'usuarioNombre': usuarioNombre,
        'fecha': fecha,
      };
}
