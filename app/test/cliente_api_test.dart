import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mino_app/nucleo/cliente_api.dart';
import 'package:mino_app/nucleo/config_local.dart';
import 'package:mino_app/nucleo/descubrimiento.dart';
import 'package:mino_app/nucleo/proveedores.dart';
import 'package:mino_server/mino_server.dart';
import 'package:mino_shared/mino_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

/// Prueba la app contra un servidor Mino real (en memoria, en un puerto libre).
void main() {
  late HttpServer http;
  late BaseDatos bd;
  late String url;
  late Directory fotos;

  setUpAll(() async {
    bd = BaseDatos.enMemoria();
    fotos = Directory.systemTemp.createTempSync('mino_app_test_');
    final s = Servicios(bd, carpetaFotos: fotos.path, costoBcrypt: 4);
    cargarDatosDemo(s);
    http = await shelf_io.serve(crearManejador(s), InternetAddress.loopbackIPv4, 0);
    url = 'http://127.0.0.1:${http.port}';
  });

  tearDownAll(() async {
    await http.close(force: true);
    bd.cerrar();
    fotos.deleteSync(recursive: true);
  });

  Future<ClienteApi> ingresar(String nombre, String pin, {void Function(String)? alExpirar}) async {
    final publico = ClienteApi(urlBase: url);
    final u = (await publico.usuariosParaIngresar()).firstWhere((u) => u.nombre == nombre);
    final r = await publico.iniciarSesion(u.id, pin);
    return ClienteApi(urlBase: url, token: r.token, alExpirarSesion: alExpirar);
  }

  test('reconoce un servidor Mino y rechaza direcciones sin servidor', () async {
    expect(await ClienteApi.probar(url), 'Minimarket Mino');
    await expectLater(
      ClienteApi.probar('http://127.0.0.1:1'),
      throwsA(isA<ErrorMino>().having((e) => e.sinConexion, 'sinConexion', isTrue)),
    );
  });

  test('la sesión (Riverpod) se conecta, inicia sesión y la cierra', () async {
    SharedPreferences.setMockInitialValues({});
    final contenedor = ProviderContainer(
      overrides: [configLocalProvider.overrideWithValue(ConfigLocal(await SharedPreferences.getInstance()))],
    );
    addTearDown(contenedor.dispose);
    final sesion = contenedor.read(sesionProvider.notifier);

    await sesion.elegirServidor(url);
    final admin = (await contenedor.read(apiProvider).usuariosParaIngresar())
        .firstWhere((u) => u.rol == Rol.admin);
    await sesion.iniciarSesion(admin.id, '1234');
    expect(contenedor.read(sesionProvider).conSesion, isTrue);
    expect((await contenedor.read(apiProvider).yo()).id, admin.id);

    await sesion.cerrarSesion();
    expect(contenedor.read(sesionProvider).conSesion, isFalse);
  });

  test('PIN incorrecto muestra el mensaje del servidor', () async {
    final api = ClienteApi(urlBase: url);
    final u = (await api.usuariosParaIngresar()).first;
    await expectLater(
      api.iniciarSesion(u.id, '0000'),
      throwsA(isA<ErrorMino>().having((e) => e.mensaje, 'mensaje', 'PIN incorrecto')),
    );
  });

  test('flujo del reponedor: buscar, crear, dar entrada y ajustar', () async {
    final api = await ingresar('Rubén Reponedor', '2222');

    final lista = await api.productos(texto: 'inca kola');
    expect(lista.productos, isNotEmpty);
    expect(lista.productos.first.precioCompra, isNull, reason: 'el reponedor no ve costos');

    // Escanea un código que no existe → lo crea (RF-08).
    expect(await api.productoPorCodigo('7759876543210'), isNull);
    final nuevo = await api.crearProducto({
      'id': nuevoId(),
      'codigoBarras': '7759876543210',
      'nombre': 'Galleta de prueba',
      'unidad': 'UNIDAD',
    });
    expect((await api.productoPorCodigo('7759876543210'))!.id, nuevo.id);

    final conStock = await api.registrarEntrada(SolicitudEntrada(
      id: nuevoId(),
      productoId: nuevo.id,
      cantidad: aMilesimas(12),
      fechaVencimiento: '2027-06-30',
    ));
    expect(conStock.stock, 12000);

    final ajustado = await api.registrarAjuste(SolicitudAjuste(
      id: nuevoId(),
      productoId: nuevo.id,
      cantidadContada: aMilesimas(10),
      motivo: 'Conteo',
    ));
    expect(ajustado.stock, 10000);

    final movs = await api.movimientos(nuevo.id);
    expect(movs.map((m) => m.tipo), [TipoMovimiento.ajuste, TipoMovimiento.entrada]);
  });

  test('el cajero no puede crear productos', () async {
    final api = await ingresar('Carla Cajera', '1111');
    await expectLater(
      api.crearProducto({'nombre': 'No debería'}),
      throwsA(isA<ErrorMino>().having((e) => e.codigoHttp, 'codigo', 403)),
    );
  });

  test('el administrador sube una foto e importa un CSV', () async {
    final api = await ingresar('Administrador', '1234');
    final p = (await api.productos(texto: 'sublime')).productos.first;
    final conFoto = await api.subirFoto(p.id, [0xFF, 0xD8, 0xFF, 0xE0, 0, 1, 2, 3]);
    expect(conFoto.foto, isNotNull);

    const csv = 'codigo;nombre;categoria;precio_compra;precio_venta;stock_inicial\n'
        '7750000123456;Agua de prueba 1 L;Bebidas;1,00;1,50;10\n'
        '7750000123456;Repetida;Bebidas;1,00;1,50;10\n';
    final previa = await api.importarPrevia(csv.codeUnits);
    expect(previa.validas, hasLength(1));
    expect(previa.errores.single.numeroFila, 3);
    final r = await api.importarConfirmar(csv.codeUnits);
    expect(r.importadas, 1);
  });

  test('un token inválido avisa que la sesión expiró', () async {
    String? aviso;
    final api = ClienteApi(urlBase: url, token: 'falso', alExpirarSesion: (m) => aviso = m);
    await expectLater(api.productos(), throwsA(isA<ErrorMino>()));
    expect(aviso, isNotNull);
  });

  group('normalizarDireccion', () {
    test('acepta IP sola, con puerto o con http://', () {
      expect(normalizarDireccion('192.168.1.45'), 'http://192.168.1.45:8080');
      expect(normalizarDireccion(' 192.168.1.45:9000 '), 'http://192.168.1.45:9000');
      expect(normalizarDireccion('http://10.0.2.2:8080/'), 'http://10.0.2.2:8080');
      expect(normalizarDireccion(''), isNull);
      expect(normalizarDireccion('hola mundo/x'), isNull);
    });
  });
}
