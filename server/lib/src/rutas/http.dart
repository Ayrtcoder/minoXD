import 'dart:convert';

import 'package:shelf/shelf.dart';

import '../error_api.dart';

Response respuestaJson(Object? datos, {int estado = 200}) => Response(
      estado,
      body: jsonEncode(datos),
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// Lee el cuerpo como un objeto JSON. Un cuerpo vacío se toma como `{}`.
Future<Map<String, dynamic>> leerJson(Request peticion) async {
  final texto = utf8.decode(await leerBytes(peticion, maximo: 1024 * 1024));
  if (texto.trim().isEmpty) return {};
  final Object? datos;
  try {
    datos = jsonDecode(texto);
  } on FormatException {
    throw const ErrorApi.datosInvalidos('El cuerpo no es un JSON válido');
  }
  if (datos is! Map<String, dynamic>) {
    throw const ErrorApi.datosInvalidos('Se esperaba un objeto JSON');
  }
  return datos;
}

/// Lee el cuerpo como bytes, con un tamaño máximo.
Future<List<int>> leerBytes(Request peticion, {required int maximo}) async {
  final bytes = <int>[];
  await for (final trozo in peticion.read()) {
    bytes.addAll(trozo);
    if (bytes.length > maximo) {
      throw ErrorApi(413, 'El archivo es muy grande (máximo ${maximo ~/ (1024 * 1024)} MB)');
    }
  }
  return bytes;
}

/// Parámetro entero de la URL (?limite=50), con valor por defecto y límites.
int parametroEntero(Request p, String nombre, int defecto, {int min = 0, int max = 1 << 30}) {
  final v = int.tryParse(p.url.queryParameters[nombre] ?? '');
  if (v == null) return defecto;
  return v.clamp(min, max);
}
