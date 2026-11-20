import 'error_api.dart';

/// Lectura segura de campos de un JSON recibido. Si el tipo no es el esperado,
/// responde 400 con un mensaje claro en lugar de fallar con un error interno.
extension LecturaJson on Map<String, dynamic> {
  bool tiene(String clave) => containsKey(clave);

  String? texto(String clave) {
    final v = this[clave];
    if (v == null) return null;
    if (v is String) return v;
    throw ErrorApi.datosInvalidos('El campo "$clave" debe ser texto');
  }

  String textoRequerido(String clave) {
    final v = texto(clave)?.trim();
    if (v == null || v.isEmpty) {
      throw ErrorApi.datosInvalidos('Falta el campo "$clave"');
    }
    return v;
  }

  int? entero(String clave) {
    final v = this[clave];
    if (v == null) return null;
    if (v is int) return v;
    throw ErrorApi.datosInvalidos('El campo "$clave" debe ser un número entero');
  }

  int enteroRequerido(String clave) =>
      entero(clave) ?? (throw ErrorApi.datosInvalidos('Falta el campo "$clave"'));

  bool? booleano(String clave) {
    final v = this[clave];
    if (v == null) return null;
    if (v is bool) return v;
    throw ErrorApi.datosInvalidos('El campo "$clave" debe ser verdadero o falso');
  }
}

/// Envuelve la construcción de una solicitud de `mino_shared` (que hace casts
/// directos) para convertir errores de tipo en un 400.
T leerSolicitud<T>(T Function() construir) {
  try {
    return construir();
  } on TypeError {
    throw const ErrorApi.datosInvalidos('Faltan datos o tienen un formato incorrecto');
  } on FormatException catch (e) {
    throw ErrorApi.datosInvalidos(e.message);
  }
}
