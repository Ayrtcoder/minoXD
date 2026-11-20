import 'dart:io';
import 'dart:typed_data';

import 'package:mino_server/mino_server.dart';
import 'package:mino_shared/mino_shared.dart';
import 'package:test/test.dart';

void main() {
  group('Datos de demostración (RF-31)', () {
    late BaseDatos bd;
    late Servicios s;
    setUp(() {
      bd = BaseDatos.enMemoria();
      s = Servicios(bd, carpetaFotos: Directory.systemTemp.path, costoBcrypt: 4);
    });
    tearDown(() => bd.cerrar());

    test('carga ~300 productos, 3 usuarios, stock bajo y por vencer', () {
      final r = cargarDatosDemo(s, hoy: DateTime(2026, 11, 20));
      expect(r.productos, inInclusiveRange(280, 330));
      expect(r.usuariosCreados.map((u) => u.$2), [Rol.admin, Rol.cajero, Rol.reponedor]);

      final productos = s.repos.productos;
      final hasta = fechaATexto(DateTime.now().add(const Duration(days: 7)));
      final todos = productos.listar(hastaFecha: hasta, limite: 500).productos;
      expect(todos.every((p) => p.precioVenta > 0 && p.precioCompra! < p.precioVenta), isTrue);
      expect(todos.where((p) => p.codigoBarras == null), isNotEmpty, reason: 'productos a granel');
      expect(productos.listar(hastaFecha: hasta, filtro: FiltroProductos.stockBajo).total,
          greaterThan(10));
      expect(r.porVencer + r.vencidos, greaterThan(10));

      // Los usuarios de prueba pueden entrar.
      final cajero = s.repos.usuarios.listar().firstWhere((u) => u.rol == Rol.cajero);
      expect(s.auth.iniciarSesion(cajero.id, '1111').token, isNotEmpty);
    });

    test('no se carga dos veces sobre la misma base', () {
      cargarDatosDemo(s);
      expect(() => cargarDatosDemo(s), throwsStateError);
    });
  });

  group('mDNS', () {
    final miIp = InternetAddress('192.168.1.50');
    final otraIp = InternetAddress('10.0.0.7');

    // Pregunta PTR por _mino._tcp.local, como la hace el celular.
    Uint8List pregunta(List<String> nombre, int tipo) {
      final b = BytesBuilder()..add([0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]);
      for (final e in nombre) {
        b
          ..addByte(e.length)
          ..add(e.codeUnits);
      }
      b.add([0, 0, tipo, 0, 1]);
      return b.toBytes();
    }

    test('responde a la búsqueda del servicio con la IP de la misma red', () {
      final r = construirRespuesta(
        pregunta(['_mino', '_tcp', 'local'], 12),
        origen: InternetAddress('192.168.1.23'),
        puertoOrigen: 5353,
        direcciones: [otraIp, miIp],
        puerto: 8080,
      )!;
      final d = ByteData.sublistView(r);
      expect(d.getUint16(2), 0x8400); // respuesta autoritativa
      expect(d.getUint16(6), 1); // 1 respuesta (PTR)
      expect(d.getUint16(10), 3); // SRV + TXT + A
      // Contiene la IP correcta y no la de otra red.
      expect(_contiene(r, miIp.rawAddress), isTrue);
      expect(_contiene(r, otraIp.rawAddress), isFalse);
      // Puerto 8080 en el SRV.
      expect(_contiene(r, [0x1F, 0x90]), isTrue);
    });

    test('ignora preguntas por otros servicios', () {
      final r = construirRespuesta(
        pregunta(['_googlecast', '_tcp', 'local'], 12),
        origen: InternetAddress('192.168.1.23'),
        puertoOrigen: 5353,
        direcciones: [miIp],
        puerto: 8080,
      );
      expect(r, isNull);
    });
  });
}

bool _contiene(List<int> datos, List<int> parte) {
  for (var i = 0; i + parte.length <= datos.length; i++) {
    var ok = true;
    for (var j = 0; j < parte.length && ok; j++) {
      ok = datos[i + j] == parte[j];
    }
    if (ok) return true;
  }
  return false;
}
