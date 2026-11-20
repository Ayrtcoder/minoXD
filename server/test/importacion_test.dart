import 'dart:convert';
import 'dart:io';

import 'package:mino_server/src/servicios/lector_csv.dart';
import 'package:mino_shared/mino_shared.dart';
import 'package:test/test.dart';

import 'ayudantes.dart';

void main() {
  late ServidorDePrueba srv;
  setUp(() => srv = ServidorDePrueba());
  tearDown(() => srv.cerrar());

  group('Lector CSV', () {
    test('detecta punto y coma, comas y comillas', () {
      expect(leerCsv(utf8.encode('a;b;c\n1;2;3')), [['a', 'b', 'c'], ['1', '2', '3']]);
      expect(leerCsv(utf8.encode('a,b\r\n"x, y","di ""hola"""')), [['a', 'b'], ['x, y', 'di "hola"']]);
    });

    test('entiende archivos de Excel en Windows-1252 y con BOM', () {
      final latin = latin1.encode('nombre;categoria\nAzúcar;Lácteos');
      expect(leerCsv(latin)[1], ['Azúcar', 'Lácteos']);
      final conBom = [0xEF, 0xBB, 0xBF, ...utf8.encode('nombre\nPiña')];
      expect(leerCsv(conBom), [['nombre'], ['Piña']]);
    });
  });

  group('Importación (RF-30)', () {
    test('la vista previa muestra los errores sin guardar nada', () async {
      final bytes = File('ejemplos/productos_con_errores.csv').readAsBytesSync();
      final r = await srv.pedir('POST', Rutas.importarPrevia, como: srv.admin, bytes: bytes);
      expect(r.estado, 200, reason: '$r');
      final res = ResultadoImportacion.fromJson(r.json);
      expect(res.filasLeidas, 7);
      expect(res.validas.map((f) => f.nombre), ['Fideo cabello de ángel 250 g', 'Choclo desgranado']);

      final errores = {for (final e in res.errores) e.numeroFila: e.mensaje};
      expect(errores[3], contains('repetido'));
      expect(errores[4], contains('precio de compra vacío'));
      expect(errores[5], contains('unidad "botella"'));
      expect(errores[6], contains('stock inicial'));
      expect(errores[7], contains('fecha'));

      expect(srv.servicios.repos.productos.listar(hastaFecha: '9999-12-31').total, 0);
    });

    test('al confirmar crea productos, categorías y lotes', () async {
      final bytes = File('ejemplos/productos_ejemplo.csv').readAsBytesSync();
      final r = await srv.pedir('POST', Rutas.importarConfirmar, como: srv.admin, bytes: bytes);
      expect(r.estado, 200, reason: '$r');
      expect(r.json['importadas'], 8);
      expect(r.json['errores'], isEmpty);

      final repo = srv.servicios.repos.productos;
      final yogurt = repo.buscarPorCodigo('7759999000042')!;
      expect(yogurt.categoriaNombre, 'Lácteos');
      expect(yogurt.precioVenta, 480);
      expect(yogurt.stock, 10000);
      expect(yogurt.proximoVencimiento, '2026-12-05');

      final camote = repo.listar(texto: 'camote', hastaFecha: '9999-12-31').productos.single;
      expect(camote.unidad, Unidad.kg);
      expect(camote.stock, 8500);
      expect(esEan13Valido(camote.codigoBarras!), isTrue, reason: 'recibe un código interno');

      // Un código que ya existe ahora es un error.
      final otraVez = await srv.pedir('POST', Rutas.importarPrevia, como: srv.admin, bytes: bytes);
      expect((otraVez.json['errores'] as List), hasLength(6)); // las 6 con código
    });

    test('acepta cabeceras con tildes y mayúsculas', () {
      final csv = 'Código,Nombre,Categoría,Precio de Compra,Precio de Venta,Stock Inicial\n'
          '123456,Pan de yema,Panadería,0.20,0.30,50\n';
      final r = srv.servicios.importacion.analizar(utf8.encode(csv));
      expect(r.errores, isEmpty, reason: '${r.errores}');
      expect(r.validas.single.precioVenta, 30);
    });

    test('avisa si faltan columnas obligatorias', () {
      final r = srv.servicios.importacion.analizar(utf8.encode('nombre;categoria\nA;B'));
      expect(r.errores.single.numeroFila, 0);
      expect(r.errores.single.mensaje, contains('precio compra'));
    });

    test('código convertido por Excel en "7,75E+12" se rechaza', () {
      final r = srv.servicios.importacion.analizar(utf8.encode(
          'codigo;nombre;precio_compra;precio_venta\n7,75123E+12;Algo;1;2\n7751234567893.0;Otro;1;2'));
      expect(r.errores.single.numeroFila, 2);
      expect(r.validas.single.codigo, '7751234567893');
    });
  });
}
