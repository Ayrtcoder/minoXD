/// Identificadores y fechas.
library;

import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Nuevo identificador único (UUID v4). Lo genera quien crea el registro.
String nuevoId() => _uuid.v4();

/// `true` si [texto] tiene forma de UUID.
bool esUuid(String texto) => RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
        caseSensitive: false)
    .hasMatch(texto);

/// Fecha y hora actual en UTC, en ISO 8601 (así se guarda y se envía).
String ahoraIso() => DateTime.now().toUtc().toIso8601String();

/// Fecha de hoy (hora local de la tienda) como "AAAA-MM-DD".
String hoyTexto() => fechaATexto(DateTime.now());

String fechaATexto(DateTime f) =>
    '${f.year.toString().padLeft(4, '0')}-${f.month.toString().padLeft(2, '0')}-'
    '${f.day.toString().padLeft(2, '0')}';

/// "2026-12-31" → "31/12/2026" (para mostrar).
String formatearFecha(String fechaIso) {
  final f = DateTime.tryParse(fechaIso);
  if (f == null) return fechaIso;
  final l = fechaIso.length > 10 ? f.toLocal() : f;
  return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}/${l.year}';
}

/// Lee una fecha de vencimiento: "2026-12-31" o "31/12/2026" (como la guarda
/// Excel en Perú). Devuelve "AAAA-MM-DD" o `null` si no es válida.
String? leerFecha(String texto) {
  final t = texto.trim();
  int a, m, d;
  var r = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(t);
  if (r != null) {
    a = int.parse(r.group(1)!);
    m = int.parse(r.group(2)!);
    d = int.parse(r.group(3)!);
  } else {
    r = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(t);
    if (r == null) return null;
    d = int.parse(r.group(1)!);
    m = int.parse(r.group(2)!);
    a = int.parse(r.group(3)!);
  }
  final f = DateTime(a, m, d);
  if (f.year != a || f.month != m || f.day != d) return null; // ej. 31/02
  return fechaATexto(f);
}

/// Días desde hoy hasta [fecha] ("AAAA-MM-DD"). Negativo si ya pasó.
int diasHasta(String fecha, {DateTime? hoy}) {
  final h = hoy ?? DateTime.now();
  final inicio = DateTime.utc(h.year, h.month, h.day);
  final f = DateTime.parse(fecha);
  return DateTime.utc(f.year, f.month, f.day).difference(inicio).inDays;
}
