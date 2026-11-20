/// Códigos de barras EAN-13.
library;

/// Dígito de control EAN-13 para los primeros 12 dígitos.
int digitoControlEan13(String doceDigitos) {
  assert(doceDigitos.length == 12);
  var suma = 0;
  for (var i = 0; i < 12; i++) {
    final d = doceDigitos.codeUnitAt(i) - 48;
    suma += i.isEven ? d : d * 3;
  }
  return (10 - suma % 10) % 10;
}

/// Código interno para productos sin código de barras (RF-06), como el pan o la
/// fruta a granel. Empieza con "2" (prefijo reservado para uso interno de la
/// tienda) y es un EAN-13 válido, así que se puede imprimir y escanear.
String codigoInterno(int numero) {
  final base = '2${numero.toString().padLeft(11, '0')}';
  return '$base${digitoControlEan13(base)}';
}

/// `true` si [codigo] es un EAN-13 con dígito de control correcto.
bool esEan13Valido(String codigo) =>
    RegExp(r'^\d{13}$').hasMatch(codigo) &&
    digitoControlEan13(codigo.substring(0, 12)) == codigo.codeUnitAt(12) - 48;
