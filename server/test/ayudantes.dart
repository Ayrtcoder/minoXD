import 'dart:convert';
import 'dart:io';

import 'package:mino_server/mino_server.dart';
import 'package:mino_shared/mino_shared.dart';
import 'package:shelf/shelf.dart';

/// Servidor completo en memoria para las pruebas: no abre puertos ni toca el
/// disco (salvo una carpeta temporal para fotos).
class ServidorDePrueba {
  ServidorDePrueba._(this.bd, this.servicios, this.manejador, this.carpetaFotos);

  factory ServidorDePrueba() {
    final bd = BaseDatos.enMemoria();
    final fotos = Directory.systemTemp.createTempSync('mino_fotos_').path;
    // Costo bcrypt bajo para que las pruebas sean rápidas.
    final s = Servicios(bd, carpetaFotos: fotos, costoBcrypt: 4);
    final srv = ServidorDePrueba._(bd, s, crearManejador(s), fotos);
    srv.admin = s.usuarios.crear(nombre: 'Admin', rol: Rol.admin, pin: '1234');
    srv.cajero = s.usuarios.crear(nombre: 'Caja', rol: Rol.cajero, pin: '1111');
    srv.reponedor = s.usuarios.crear(nombre: 'Repo', rol: Rol.reponedor, pin: '2222');
    return srv;
  }

  final BaseDatos bd;
  final Servicios servicios;
  final Handler manejador;
  final String carpetaFotos;
  late final Usuario admin;
  late final Usuario cajero;
  late final Usuario reponedor;
  final _tokens = <String, String>{};

  static const _pines = {'Admin': '1234', 'Caja': '1111', 'Repo': '2222'};

  void cerrar() {
    bd.cerrar();
    Directory(carpetaFotos).deleteSync(recursive: true);
  }

  Future<String> token(Usuario u) async {
    if (_tokens[u.id] != null) return _tokens[u.id]!;
    final r = await pedir('POST', Rutas.login,
        cuerpo: {'usuarioId': u.id, 'pin': _pines[u.nombre]});
    if (r.estado != 200) throw StateError('No se pudo iniciar sesión: ${r.json}');
    return _tokens[u.id] = r.json['token'] as String;
  }

  /// Hace una petición. [como] = usuario que la hace (con su token).
  Future<Respuesta> pedir(
    String metodo,
    String ruta, {
    Object? cuerpo,
    List<int>? bytes,
    Usuario? como,
    Map<String, String>? cabeceras,
  }) async {
    final h = <String, String>{...?cabeceras};
    if (como != null) h['authorization'] = 'Bearer ${await token(como)}';
    final peticion = Request(
      metodo,
      Uri.parse('http://localhost$ruta'),
      headers: h,
      body: bytes ?? (cuerpo == null ? null : jsonEncode(cuerpo)),
    );
    final respuesta = await manejador(peticion);
    final datos = <int>[];
    await for (final trozo in respuesta.read()) {
      datos.addAll(trozo);
    }
    final esJson = respuesta.headers['content-type']?.contains('json') ?? false;
    return Respuesta(
        respuesta.statusCode, esJson && datos.isNotEmpty ? jsonDecode(utf8.decode(datos)) : datos);
  }

  /// Crea un producto directamente (sin pasar por HTTP).
  Producto crearProducto({
    String nombre = 'Inca Kola 500 ml',
    String? codigo = '7750000000017',
    Unidad unidad = Unidad.unidad,
    int precioCompra = 180,
    int precioVenta = 250,
    int stockMinimo = 5000,
  }) =>
      servicios.productos.crear({
        'nombre': nombre,
        'codigoBarras': codigo,
        'unidad': unidad.codigo,
        'precioCompra': precioCompra,
        'precioVenta': precioVenta,
        'stockMinimo': stockMinimo,
      }, admin);

  Lote entrada(Producto p, int cantidad, {String? vence}) =>
      servicios.stock.registrarEntrada(
        SolicitudEntrada(
            id: nuevoId(), productoId: p.id, cantidad: cantidad, fechaVencimiento: vence),
        admin,
      );

  int stock(Producto p) => servicios.repos.inventario.stock(p.id);
}

class Respuesta {
  Respuesta(this.estado, this.cuerpo);
  final int estado;
  final dynamic cuerpo;

  Map<String, dynamic> get json => cuerpo as Map<String, dynamic>;
  List<dynamic> get lista => cuerpo as List<dynamic>;
  String? get error => cuerpo is Map ? (cuerpo as Map)['error'] as String? : null;

  @override
  String toString() => 'Respuesta($estado, $cuerpo)';
}

/// "AAAA-MM-DD" a [dias] de hoy.
String enDias(int dias) => fechaATexto(DateTime.now().add(Duration(days: dias)));
