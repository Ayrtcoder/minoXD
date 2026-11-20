/// Utilidades de texto.
library;

const _conTilde = 'áàäâãéèëêíìïîóòöôõúùüûñç';
const _sinTilde = 'aaaaaeeeeiiiiooooouuuunc';

/// Minúsculas, sin tildes y con espacios simples: "  Azúcar  RUBIA " → "azucar rubia".
/// Sirve para buscar sin importar cómo se escribió.
String normalizarTexto(String texto) {
  final b = StringBuffer();
  for (final c in texto.toLowerCase().split('')) {
    final i = _conTilde.indexOf(c);
    b.write(i >= 0 ? _sinTilde[i] : c);
  }
  return b.toString().trim().replaceAll(RegExp(r'\s+'), ' ');
}
