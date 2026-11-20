import 'package:mino_shared/mino_shared.dart';
import 'package:test/test.dart';

import 'ayudantes.dart';

void main() {
  late ServidorDePrueba srv;
  setUp(() => srv = ServidorDePrueba());
  tearDown(() => srv.cerrar());

  group('Inicio de sesión', () {
    test('/api/salud responde sin token', () async {
      final r = await srv.pedir('GET', Rutas.salud);
      expect(r.estado, 200);
      expect(r.json['app'], identificadorApp);
    });

    test('lista los usuarios activos sin exponer el PIN', () async {
      final r = await srv.pedir('GET', Rutas.usuariosLogin);
      expect(r.estado, 200);
      expect(r.lista, hasLength(3));
      expect(r.lista.first, isNot(contains('pin_hash')));
    });

    test('PIN correcto devuelve token; incorrecto, 401', () async {
      final ok = await srv.pedir('POST', Rutas.login,
          cuerpo: {'usuarioId': srv.cajero.id, 'pin': '1111'});
      expect(ok.estado, 200);
      expect(ok.json['token'], isA<String>());
      expect(ok.json['usuario']['rol'], 'CAJERO');

      final mal = await srv.pedir('POST', Rutas.login,
          cuerpo: {'usuarioId': srv.cajero.id, 'pin': '9999'});
      expect(mal.estado, 401);
      expect(mal.error, 'PIN incorrecto');
    });

    test('bloquea tras 5 intentos fallidos', () async {
      for (var i = 0; i < 5; i++) {
        await srv.pedir('POST', Rutas.login,
            cuerpo: {'usuarioId': srv.cajero.id, 'pin': '0000'});
      }
      final r = await srv.pedir('POST', Rutas.login,
          cuerpo: {'usuarioId': srv.cajero.id, 'pin': '1111'});
      expect(r.estado, 429);
    });

    test('sin token o con token falso: 401', () async {
      expect((await srv.pedir('GET', Rutas.productos)).estado, 401);
      final r = await srv.pedir('GET', Rutas.productos,
          cabeceras: {'authorization': 'Bearer inventado'});
      expect(r.estado, 401);
    });

    test('un usuario desactivado pierde la sesión al instante', () async {
      await srv.token(srv.cajero);
      srv.servicios.usuarios.actualizar(srv.cajero.id, activo: false);
      final r = await srv.pedir('GET', Rutas.yo, como: srv.cajero);
      expect(r.estado, 401);
    });

    test('el PIN se guarda con hash, nunca en texto plano', () {
      final hash = srv.servicios.repos.usuarios.pinHash(srv.admin.id)!;
      expect(hash, isNot('1234'));
      expect(hash, startsWith(r'$2'));
    });
  });

  group('Permisos validados en el servidor', () {
    test('el cajero no puede crear productos', () async {
      final r = await srv.pedir('POST', Rutas.productos,
          como: srv.cajero, cuerpo: {'nombre': 'Algo', 'precioVenta': 100});
      expect(r.estado, 403);
    });

    test('el cajero no puede registrar entradas de mercadería', () async {
      final p = srv.crearProducto();
      final r = await srv.pedir('POST', Rutas.entradas, como: srv.cajero, cuerpo: {
        'id': nuevoId(),
        'productoId': p.id,
        'cantidad': 1000,
      });
      expect(r.estado, 403);
    });

    test('solo el administrador ve el precio de compra', () async {
      final p = srv.crearProducto();
      for (final (u, ve) in [(srv.admin, true), (srv.cajero, false), (srv.reponedor, false)]) {
        final r = await srv.pedir('GET', '${Rutas.productos}/${p.id}', como: u);
        expect(r.estado, 200);
        expect(r.json['producto']['precioCompra'], ve ? 180 : isNull, reason: u.nombre);
      }
    });

    test('el reponedor crea productos sin precios', () async {
      final r = await srv.pedir('POST', Rutas.productos, como: srv.reponedor, cuerpo: {
        'nombre': 'Chicha morada 1 L',
        'precioVenta': 99999,
        'precioCompra': 1,
      });
      expect(r.estado, 201);
      final p = srv.servicios.productos.obtener(r.json['id'] as String);
      expect(p.precioVenta, 0);
      expect(p.precioCompra, 0);
    });

    test('el reponedor edita datos básicos pero no precios ni el estado', () async {
      final p = srv.crearProducto();
      final r = await srv.pedir('PUT', '${Rutas.productos}/${p.id}', como: srv.reponedor, cuerpo: {
        'nombre': 'Inca Kola 500 ml (nuevo)',
        'precioVenta': 1,
        'activo': false,
      });
      expect(r.estado, 200);
      final x = srv.servicios.productos.obtener(p.id);
      expect(x.nombre, 'Inca Kola 500 ml (nuevo)');
      expect(x.precioVenta, 250);
      expect(x.activo, isTrue);
    });

    test('solo el administrador gestiona usuarios', () async {
      final r = await srv.pedir('GET', Rutas.usuarios, como: srv.reponedor);
      expect(r.estado, 403);
      final ok = await srv.pedir('GET', Rutas.usuarios, como: srv.admin);
      expect(ok.estado, 200);
    });

    test('solo el administrador importa CSV', () async {
      final r = await srv.pedir('POST', Rutas.importarPrevia, como: srv.reponedor, bytes: [1]);
      expect(r.estado, 403);
    });
  });

  group('Usuarios (RF-27)', () {
    test('crea, edita y desactiva usuarios', () async {
      final r = await srv.pedir('POST', Rutas.usuarios,
          como: srv.admin, cuerpo: {'nombre': 'Lucía', 'rol': 'CAJERO', 'pin': '4321'});
      expect(r.estado, 201);
      final id = r.json['id'] as String;

      final login = await srv.pedir('POST', Rutas.login, cuerpo: {'usuarioId': id, 'pin': '4321'});
      expect(login.estado, 200);

      final e = await srv.pedir('PUT', '${Rutas.usuarios}/$id',
          como: srv.admin, cuerpo: {'rol': 'REPONEDOR', 'activo': false});
      expect(e.estado, 200);
      expect(e.json['rol'], 'REPONEDOR');
      expect(e.json['activo'], false);
    });

    test('valida el PIN de 4 a 6 dígitos y nombres repetidos', () async {
      final corto = await srv.pedir('POST', Rutas.usuarios,
          como: srv.admin, cuerpo: {'nombre': 'X1', 'rol': 'CAJERO', 'pin': '12'});
      expect(corto.estado, 400);
      final letras = await srv.pedir('POST', Rutas.usuarios,
          como: srv.admin, cuerpo: {'nombre': 'X2', 'rol': 'CAJERO', 'pin': '12ab'});
      expect(letras.estado, 400);
      final repetido = await srv.pedir('POST', Rutas.usuarios,
          como: srv.admin, cuerpo: {'nombre': 'caja', 'rol': 'CAJERO', 'pin': '1234'});
      expect(repetido.estado, 409);
    });

    test('no deja al sistema sin administradores', () async {
      final r = await srv.pedir('PUT', '${Rutas.usuarios}/${srv.admin.id}',
          como: srv.admin, cuerpo: {'activo': false});
      expect(r.estado, 409);
    });
  });
}
