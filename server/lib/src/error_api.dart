/// Error que se devuelve a la app como `{"error": mensaje}` con [codigoHttp].
class ErrorApi implements Exception {
  const ErrorApi(this.codigoHttp, this.mensaje);

  const ErrorApi.datosInvalidos(this.mensaje) : codigoHttp = 400;
  const ErrorApi.noAutenticado(this.mensaje) : codigoHttp = 401;
  const ErrorApi.sinPermiso([this.mensaje = 'No tienes permiso para hacer esto'])
      : codigoHttp = 403;
  const ErrorApi.noEncontrado(this.mensaje) : codigoHttp = 404;
  const ErrorApi.conflicto(this.mensaje) : codigoHttp = 409;
  const ErrorApi.demasiados(this.mensaje) : codigoHttp = 429;

  final int codigoHttp;
  final String mensaje;

  @override
  String toString() => 'ErrorApi($codigoHttp): $mensaje';
}
