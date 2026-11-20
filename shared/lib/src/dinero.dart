/// Dinero siempre en **céntimos** (enteros). S/ 12.50 = 1250.
library;

/// 1250 → "S/ 12.50"; 125000 → "S/ 1,250.00"; -300 → "-S/ 3.00".
String formatearSoles(int centimos) {
  final signo = centimos < 0 ? '-' : '';
  final abs = centimos.abs();
  final cent = (abs % 100).toString().padLeft(2, '0');
  return '${signo}S/ ${_conMiles(abs ~/ 100)}.$cent';
}

/// 1250 → "12.50" (para llenar un campo de texto).
String centimosATexto(int centimos) {
  final signo = centimos < 0 ? '-' : '';
  final abs = centimos.abs();
  return '$signo${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
}

/// Lee lo que escribe una persona o un CSV: "12.5", "12,50", "S/ 12.50",
/// "1,250.00". Devuelve `null` si no es un monto válido. No admite negativos.
int? leerSoles(String texto) {
  var t = texto.trim().replaceFirst(RegExp(r'^S/\.?', caseSensitive: false), '');
  t = t.replaceAll(' ', '');
  if (t.isEmpty) return null;

  final ultimoPunto = t.lastIndexOf('.');
  final ultimaComa = t.lastIndexOf(',');
  if (ultimoPunto >= 0 && ultimaComa >= 0) {
    // El último separador es el decimal; el otro es de miles.
    t = ultimoPunto > ultimaComa
        ? t.replaceAll(',', '')
        : t.replaceAll('.', '').replaceAll(',', '.');
  } else if (ultimaComa >= 0) {
    t = t.replaceAll(',', '.');
  }

  final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(t);
  if (m == null) return null;
  final enteros = int.parse(m.group(1)!);
  final decimales = int.parse((m.group(2) ?? '').padRight(2, '0'));
  return enteros * 100 + decimales;
}

/// Ganancia de un producto (RF-04): monto en céntimos y porcentaje sobre el
/// precio de compra. Si no hay precio de compra el porcentaje es `null`.
({int centimos, double? porcentaje}) calcularMargen({
  required int precioCompra,
  required int precioVenta,
}) {
  final ganancia = precioVenta - precioCompra;
  final porcentaje = precioCompra > 0 ? ganancia * 100 / precioCompra : null;
  return (centimos: ganancia, porcentaje: porcentaje);
}

String _conMiles(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}
