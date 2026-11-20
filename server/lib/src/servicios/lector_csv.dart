import 'dart:convert';

/// Convierte los bytes de un archivo CSV en filas de texto.
///
/// Pensado para archivos guardados desde Excel:
/// - Acepta UTF-8 (con o sin BOM) y también Windows-1252/Latin-1, que es lo que
///   usa Excel con "CSV (delimitado por comas)" en Windows.
/// - Detecta el separador: `;` (Excel en español), `,` o tabulación.
/// - Respeta comillas: `"Galleta ""Soda"", 6 und"` es un solo campo.
List<List<String>> leerCsv(List<int> bytes) {
  var texto = _decodificar(bytes);
  if (texto.startsWith('﻿')) texto = texto.substring(1);
  texto = texto.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

  final primeraLinea = texto.split('\n').first;
  final separador = _detectarSeparador(primeraLinea);

  final filas = <List<String>>[];
  var fila = <String>[];
  final campo = StringBuffer();
  var entreComillas = false;

  for (var i = 0; i < texto.length; i++) {
    final c = texto[i];
    if (entreComillas) {
      if (c == '"') {
        if (i + 1 < texto.length && texto[i + 1] == '"') {
          campo.write('"');
          i++;
        } else {
          entreComillas = false;
        }
      } else {
        campo.write(c);
      }
    } else if (c == '"') {
      entreComillas = true;
    } else if (c == separador) {
      fila.add(campo.toString());
      campo.clear();
    } else if (c == '\n') {
      fila.add(campo.toString());
      campo.clear();
      filas.add(fila);
      fila = <String>[];
    } else {
      campo.write(c);
    }
  }
  if (campo.isNotEmpty || fila.isNotEmpty) {
    fila.add(campo.toString());
    filas.add(fila);
  }
  return filas;
}

String _decodificar(List<int> bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException {
    // No es UTF-8 válido: probablemente Windows-1252 de Excel.
    return latin1.decode(bytes);
  }
}

String _detectarSeparador(String linea) {
  final candidatos = {';': 0, ',': 0, '\t': 0};
  for (final c in linea.split('')) {
    if (candidatos.containsKey(c)) candidatos[c] = candidatos[c]! + 1;
  }
  final mejor = candidatos.entries.reduce((a, b) => b.value > a.value ? b : a);
  return mejor.value == 0 ? ',' : mejor.key;
}
