import 'dart:async';

import 'package:dio/dio.dart';
import 'package:mino_shared/mino_shared.dart';

/// Error que se muestra tal cual a la persona.
class ErrorMino implements Exception {
  const ErrorMino(this.mensaje, {this.codigoHttp, this.sinConexion = false});
  final String mensaje;
  final int? codigoHttp;
  final bool sinConexion;

  @override
  String toString() => mensaje;
}

/// Habla con el servidor Mino por HTTP + JSON en la red local.
class ClienteApi {
  ClienteApi({required this.urlBase, this.token, this.alExpirarSesion})
      : _dio = Dio(BaseOptions(
          baseUrl: urlBase,
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 20),
          sendTimeout: const Duration(seconds: 30),
          headers: {if (token != null) 'Authorization': 'Bearer $token'},
        ));

  final String urlBase;
  final String? token;

  /// Se llama cuando el servidor responde 401 (sesión vencida o usuario desactivado).
  final void Function(String mensaje)? alExpirarSesion;
  final Dio _dio;

  Map<String, String> get cabecerasAuth =>
      {if (token != null) 'Authorization': 'Bearer $token'};

  String urlFoto(String archivo) => '$urlBase${Rutas.fotos}/$archivo';

  /// Prueba si en [url] hay un servidor Mino. Devuelve el nombre de la tienda.
  static Future<String> probar(String url) async {
    final api = ClienteApi(urlBase: url);
    final r = await api._pedir(() => api._dio.get(Rutas.salud,
        options: Options(receiveTimeout: const Duration(seconds: 4))));
    final datos = r as Map<String, dynamic>;
    if (datos['app'] != identificadorApp) {
      throw const ErrorMino('Esa dirección responde, pero no es un servidor Mino');
    }
    return datos['tienda'] as String? ?? 'Mino';
  }

  Future<dynamic> _pedir(Future<Response<dynamic>> Function() peticion,
      {bool avisarSesion = true}) async {
    try {
      return (await peticion()).data;
    } on DioException catch (e) {
      final r = e.response;
      if (r == null) {
        throw ErrorMino(
          'No se pudo conectar con el servidor ($urlBase). '
          'Revisa que la PC esté encendida, con el servidor abierto, y que el '
          'celular esté en el mismo WiFi.',
          sinConexion: true,
        );
      }
      final datos = r.data;
      final mensaje = datos is Map && datos['error'] is String
          ? datos['error'] as String
          : 'Error del servidor (${r.statusCode})';
      if (r.statusCode == 401 && avisarSesion) alExpirarSesion?.call(mensaje);
      throw ErrorMino(mensaje, codigoHttp: r.statusCode);
    }
  }

  Map<String, dynamic> _mapa(dynamic d) => d as Map<String, dynamic>;
  List<Map<String, dynamic>> _lista(dynamic d) =>
      (d as List).cast<Map<String, dynamic>>();

  /// Envía bytes tal cual (fotos, CSV). Dio necesita un Stream para no
  /// convertirlos en JSON.
  Future<dynamic> _enviarBytes(String metodo, String ruta, List<int> bytes, String tipo) =>
      _pedir(() => _dio.request(
            ruta,
            data: Stream.fromIterable([bytes]),
            options: Options(method: metodo, headers: {
              Headers.contentTypeHeader: tipo,
              Headers.contentLengthHeader: bytes.length,
            }),
          ));

  // ------------------------------------------------------------- Sesión

  /// Usuarios activos para la pantalla de inicio de sesión.
  Future<List<Usuario>> usuariosParaIngresar() async => [
        for (final u in _lista(await _pedir(() => _dio.get(Rutas.usuariosLogin))))
          Usuario.fromJson(u),
      ];

  Future<({String token, Usuario usuario})> iniciarSesion(String usuarioId, String pin) async {
    final d = _mapa(await _pedir(
      () => _dio.post(Rutas.login, data: {'usuarioId': usuarioId, 'pin': pin}),
      avisarSesion: false,
    ));
    return (
      token: d['token'] as String,
      usuario: Usuario.fromJson(d['usuario'] as Map<String, dynamic>),
    );
  }

  Future<Usuario> yo() async => Usuario.fromJson(_mapa(await _pedir(() => _dio.get(Rutas.yo))));

  // ----------------------------------------------------------- Productos

  Future<({List<Producto> productos, int total})> productos({
    String texto = '',
    String? categoriaId,
    FiltroProductos filtro = FiltroProductos.todos,
    bool inactivos = false,
    int desde = 0,
    int limite = 40,
  }) async {
    final d = _mapa(await _pedir(() => _dio.get(Rutas.productos, queryParameters: {
          if (texto.trim().isNotEmpty) 'texto': texto.trim(),
          'categoriaId': ?categoriaId,
          if (filtro != FiltroProductos.todos) 'filtro': filtro.codigo,
          if (inactivos) 'inactivos': '1',
          'desde': desde,
          'limite': limite,
        })));
    return (
      productos: [for (final p in _lista(d['productos'])) Producto.fromJson(p)],
      total: d['total'] as int,
    );
  }

  /// Producto por código escaneado, o `null` si no existe.
  Future<Producto?> productoPorCodigo(String codigo) async {
    try {
      return Producto.fromJson(_mapa(await _pedir(
          () => _dio.get('${Rutas.productoPorCodigo}/${Uri.encodeComponent(codigo)}'))));
    } on ErrorMino catch (e) {
      if (e.codigoHttp == 404) return null;
      rethrow;
    }
  }

  Future<({Producto producto, List<Lote> lotes})> detalleProducto(String id) async {
    final d = _mapa(await _pedir(() => _dio.get('${Rutas.productos}/$id')));
    return (
      producto: Producto.fromJson(_mapa(d['producto'])),
      lotes: [for (final l in _lista(d['lotes'])) Lote.fromJson(l)],
    );
  }

  Future<List<Movimiento>> movimientos(String productoId) async => [
        for (final m in _lista(await _pedir(() => _dio.get('${Rutas.productos}/$productoId/movimientos'))))
          Movimiento.fromJson(m),
      ];

  Future<Producto> crearProducto(Map<String, dynamic> datos) async =>
      Producto.fromJson(_mapa(await _pedir(() => _dio.post(Rutas.productos, data: datos))));

  Future<Producto> actualizarProducto(String id, Map<String, dynamic> datos) async =>
      Producto.fromJson(_mapa(await _pedir(() => _dio.put('${Rutas.productos}/$id', data: datos))));

  Future<Producto> subirFoto(String id, List<int> bytes) async => Producto.fromJson(
      _mapa(await _enviarBytes('PUT', '${Rutas.productos}/$id/foto', bytes, 'image/jpeg')));

  Future<String> generarCodigoInterno() async =>
      _mapa(await _pedir(() => _dio.post(Rutas.codigoInterno)))['codigo'] as String;

  // ---------------------------------------------- Categorías y proveedores

  Future<List<Categoria>> categorias() async => [
        for (final c in _lista(await _pedir(() => _dio.get(Rutas.categorias)))) Categoria.fromJson(c),
      ];

  Future<Categoria> crearCategoria(String nombre) async => Categoria.fromJson(
      _mapa(await _pedir(() => _dio.post(Rutas.categorias, data: {'id': nuevoId(), 'nombre': nombre}))));

  Future<Categoria> renombrarCategoria(String id, String nombre) async => Categoria.fromJson(
      _mapa(await _pedir(() => _dio.put('${Rutas.categorias}/$id', data: {'nombre': nombre}))));

  Future<void> eliminarCategoria(String id) => _pedir(() => _dio.delete('${Rutas.categorias}/$id'));

  Future<List<Proveedor>> proveedores() async => [
        for (final p in _lista(await _pedir(() => _dio.get(Rutas.proveedores)))) Proveedor.fromJson(p),
      ];

  // ---------------------------------------------------------- Inventario

  Future<Producto> registrarEntrada(SolicitudEntrada s) async => Producto.fromJson(
      _mapa(_mapa(await _pedir(() => _dio.post(Rutas.entradas, data: s.toJson())))['producto']));

  Future<Producto> registrarMerma(SolicitudMerma s) async => Producto.fromJson(
      _mapa(_mapa(await _pedir(() => _dio.post(Rutas.mermas, data: s.toJson())))['producto']));

  Future<Producto> registrarAjuste(SolicitudAjuste s) async => Producto.fromJson(
      _mapa(_mapa(await _pedir(() => _dio.post(Rutas.ajustes, data: s.toJson())))['producto']));

  // ------------------------------------------------------------ Usuarios

  Future<List<Usuario>> usuarios() async => [
        for (final u in _lista(await _pedir(() => _dio.get(Rutas.usuarios)))) Usuario.fromJson(u),
      ];

  Future<Usuario> crearUsuario({required String nombre, required Rol rol, required String pin}) async =>
      Usuario.fromJson(_mapa(await _pedir(() => _dio.post(Rutas.usuarios, data: {
            'id': nuevoId(),
            'nombre': nombre,
            'rol': rol.codigo,
            'pin': pin,
          }))));

  Future<Usuario> actualizarUsuario(String id, {String? nombre, Rol? rol, bool? activo, String? pin}) async =>
      Usuario.fromJson(_mapa(await _pedir(() => _dio.put('${Rutas.usuarios}/$id', data: {
            'nombre': ?nombre,
            if (rol != null) 'rol': rol.codigo,
            'activo': ?activo,
            if (pin != null && pin.isNotEmpty) 'pin': pin,
          }))));

  // ---------------------------------------------------------- Importación

  Future<ResultadoImportacion> importarPrevia(List<int> csv) async => ResultadoImportacion.fromJson(
      _mapa(await _enviarBytes('POST', Rutas.importarPrevia, csv, 'text/csv')));

  Future<ResultadoImportacion> importarConfirmar(List<int> csv) async => ResultadoImportacion.fromJson(
      _mapa(await _enviarBytes('POST', Rutas.importarConfirmar, csv, 'text/csv')));
}
