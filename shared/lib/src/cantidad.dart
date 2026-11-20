/// Cantidades de stock en **milésimas** (enteros), para todas las unidades por
/// igual: 5 unidades = 5000, 0.250 kg = 250.
library;

import 'enums.dart';

const milesimasPorUnidad = 1000;

/// Convierte una cantidad "humana" (5 o 0.25) a milésimas (5000 o 250).
int aMilesimas(num cantidad) => (cantidad * milesimasPorUnidad).round();

/// 5000 → "5"; 250 → "0.25"; con unidad: "0.25 kg".
String formatearCantidad(int milesimas, [Unidad? unidad]) {
  final signo = milesimas < 0 ? '-' : '';
  final abs = milesimas.abs();
  final resto = abs % milesimasPorUnidad;
  var texto = '$signo${abs ~/ milesimasPorUnidad}';
  if (resto != 0) {
    texto += '.${resto.toString().padLeft(3, '0').replaceFirst(RegExp(r'0+$'), '')}';
  }
  return unidad == null ? texto : '$texto ${unidad.abreviatura}';
}

/// Lee "5", "0.25", "0,250" → milésimas. `null` si no es válido o es negativo.
/// Si [permitirDecimales] es falso, solo acepta números enteros.
int? leerCantidad(String texto, {bool permitirDecimales = true}) {
  final t = texto.trim().replaceAll(',', '.');
  final m = RegExp(r'^(\d+)(?:\.(\d{1,3}))?$').firstMatch(t);
  if (m == null) return null;
  final decimales = int.parse((m.group(2) ?? '').padRight(3, '0'));
  if (!permitirDecimales && decimales != 0) return null;
  return int.parse(m.group(1)!) * milesimasPorUnidad + decimales;
}
