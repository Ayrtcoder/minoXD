/// Enumeraciones comunes. Cada valor tiene un `codigo`, que es lo que se guarda
/// en la base de datos y viaja en el JSON (en mayúsculas, como en REQUISITOS.md).
library;

enum Rol {
  admin('ADMIN', 'Administrador'),
  cajero('CAJERO', 'Cajero'),
  reponedor('REPONEDOR', 'Reponedor');

  const Rol(this.codigo, this.etiqueta);
  final String codigo;
  final String etiqueta;

  static Rol desdeCodigo(String codigo) => values.firstWhere(
        (r) => r.codigo == codigo,
        orElse: () => throw FormatException('Rol desconocido: $codigo'),
      );
}

enum Unidad {
  unidad('UNIDAD', 'Unidad', 'und'),
  kg('KG', 'Kilogramo', 'kg'),
  litro('LITRO', 'Litro', 'L'),
  paquete('PAQUETE', 'Paquete', 'paq');

  const Unidad(this.codigo, this.etiqueta, this.abreviatura);
  final String codigo;
  final String etiqueta;
  final String abreviatura;

  /// Las unidades por peso o volumen admiten decimales (0.250 kg).
  bool get admiteDecimales => this == kg || this == litro;

  static Unidad desdeCodigo(String codigo) => values.firstWhere(
        (u) => u.codigo == codigo,
        orElse: () => throw FormatException('Unidad desconocida: $codigo'),
      );

  /// Interpreta lo que alguien escribe en un CSV: "und", "Kg", "litros", "paq"...
  /// Vacío se toma como unidad. Devuelve `null` si no se reconoce.
  static Unidad? interpretar(String texto) {
    final t = texto.trim().toLowerCase();
    if (t.isEmpty) return Unidad.unidad;
    return _sinonimos[t];
  }

  static const _sinonimos = {
    'unidad': Unidad.unidad,
    'unidades': Unidad.unidad,
    'und': Unidad.unidad,
    'un': Unidad.unidad,
    'u': Unidad.unidad,
    'uni': Unidad.unidad,
    'kg': Unidad.kg,
    'kilo': Unidad.kg,
    'kilos': Unidad.kg,
    'kilogramo': Unidad.kg,
    'kilogramos': Unidad.kg,
    'litro': Unidad.litro,
    'litros': Unidad.litro,
    'l': Unidad.litro,
    'lt': Unidad.litro,
    'lts': Unidad.litro,
    'paquete': Unidad.paquete,
    'paquetes': Unidad.paquete,
    'paq': Unidad.paquete,
    'pqt': Unidad.paquete,
  };
}

enum TipoMovimiento {
  entrada('ENTRADA', 'Entrada'),
  venta('VENTA', 'Venta'),
  merma('MERMA', 'Merma'),
  ajuste('AJUSTE', 'Ajuste'),
  anulacion('ANULACION', 'Anulación');

  const TipoMovimiento(this.codigo, this.etiqueta);
  final String codigo;
  final String etiqueta;

  static TipoMovimiento desdeCodigo(String codigo) => values.firstWhere(
        (t) => t.codigo == codigo,
        orElse: () =>
            throw FormatException('Tipo de movimiento desconocido: $codigo'),
      );
}

/// Motivos sugeridos para una merma (RF-12). El motivo se guarda como texto,
/// así que también se puede escribir otro.
const motivosMerma = ['Merma', 'Vencido', 'Roto', 'Consumo interno'];
