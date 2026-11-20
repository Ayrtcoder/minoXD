import 'package:mino_shared/mino_shared.dart';
import 'package:test/test.dart';

import 'ayudantes.dart';

void main() {
  late ServidorDePrueba srv;
  setUp(() => srv = ServidorDePrueba());
  tearDown(() => srv.cerrar());

  group('Entradas de mercadería (RF-10)', () {
    test('crea un lote, sube el stock y registra el movimiento', () async {
      final p = srv.crearProducto();
      final r = await srv.pedir('POST', Rutas.entradas, como: srv.reponedor, cuerpo: {
        'id': nuevoId(),
        'productoId': p.id,
        'cantidad': 24000,
        'fechaVencimiento': '31/12/2027',
        'precioCompra': 190,
      });
      expect(r.estado, 201, reason: '$r');
      expect(r.json['lote']['fechaVencimiento'], '2027-12-31');
      // El reponedor registra el precio de compra pero no lo ve en la respuesta.
      expect(r.json['lote']['precioCompra'], isNull);
      expect(r.json['producto']['stock'], 24000);
      expect(srv.servicios.productos.obtener(p.id).precioCompra, 190);

      final hist = srv.servicios.repos.inventario.historial(p.id);
      expect(hist.single.tipo, TipoMovimiento.entrada);
      expect(hist.single.usuarioNombre, 'Repo');
    });

    test('la misma solicitud enviada dos veces no duplica el lote', () async {
      final p = srv.crearProducto();
      final cuerpo = {'id': nuevoId(), 'productoId': p.id, 'cantidad': 5000};
      await srv.pedir('POST', Rutas.entradas, como: srv.admin, cuerpo: cuerpo);
      await srv.pedir('POST', Rutas.entradas, como: srv.admin, cuerpo: cuerpo);
      expect(srv.stock(p), 5000);
    });

    test('rechaza cantidades con decimales en productos por unidad', () async {
      final p = srv.crearProducto();
      final r = await srv.pedir('POST', Rutas.entradas,
          como: srv.admin, cuerpo: {'id': nuevoId(), 'productoId': p.id, 'cantidad': 1500});
      expect(r.estado, 400);
    });

    test('acepta decimales en productos por kg', () async {
      final p = srv.crearProducto(nombre: 'Papa blanca', codigo: null, unidad: Unidad.kg);
      final r = await srv.pedir('POST', Rutas.entradas,
          como: srv.admin, cuerpo: {'id': nuevoId(), 'productoId': p.id, 'cantidad': 12750});
      expect(r.estado, 201);
      expect(srv.stock(p), 12750);
    });

    test('valida la fecha y los datos que faltan', () async {
      final p = srv.crearProducto();
      final fecha = await srv.pedir('POST', Rutas.entradas, como: srv.admin, cuerpo: {
        'id': nuevoId(), 'productoId': p.id, 'cantidad': 1000, 'fechaVencimiento': '31/02/2027',
      });
      expect(fecha.estado, 400);
      final falta = await srv.pedir('POST', Rutas.entradas, como: srv.admin, cuerpo: {'productoId': p.id});
      expect(falta.estado, 400);
    });
  });

  group('Salidas FEFO: primero el que vence antes (RF-11)', () {
    test('la merma sale del lote más próximo a vencer', () {
      final p = srv.crearProducto();
      final tarde = srv.entrada(p, 10000, vence: enDias(60));
      final pronto = srv.entrada(p, 3000, vence: enDias(5));
      final sinFecha = srv.entrada(p, 4000);

      final movs = srv.servicios.stock.registrarMerma(
        SolicitudMerma(id: nuevoId(), productoId: p.id, cantidad: 5000, motivo: 'Roto'),
        srv.reponedor,
      );

      // 3 del lote que vence en 5 días y 2 del que vence en 60.
      expect(movs.map((m) => (m.loteId, m.cantidad)), [(pronto.id, -3000), (tarde.id, -2000)]);
      final inv = srv.servicios.repos.inventario;
      expect(inv.buscarLote(pronto.id)!.cantidadActual, 0);
      expect(inv.buscarLote(tarde.id)!.cantidadActual, 8000);
      expect(inv.buscarLote(sinFecha.id)!.cantidadActual, 4000);
      expect(srv.stock(p), 12000);
    });

    test('la merma de un lote específico sale solo de ese lote', () async {
      final p = srv.crearProducto();
      srv.entrada(p, 3000, vence: enDias(5));
      final otro = srv.entrada(p, 10000, vence: enDias(60));
      final r = await srv.pedir('POST', Rutas.mermas, como: srv.reponedor, cuerpo: {
        'id': nuevoId(), 'productoId': p.id, 'cantidad': 1000, 'motivo': 'Vencido', 'loteId': otro.id,
      });
      expect(r.estado, 201);
      expect(srv.servicios.repos.inventario.buscarLote(otro.id)!.cantidadActual, 9000);
    });

    test('la merma exige motivo y no deja el stock negativo (RF-12)', () async {
      final p = srv.crearProducto();
      srv.entrada(p, 2000);
      final sinMotivo = await srv.pedir('POST', Rutas.mermas, como: srv.reponedor, cuerpo: {
        'id': nuevoId(), 'productoId': p.id, 'cantidad': 1000, 'motivo': '  ',
      });
      expect(sinMotivo.estado, 400);
      final demasiado = await srv.pedir('POST', Rutas.mermas, como: srv.reponedor, cuerpo: {
        'id': nuevoId(), 'productoId': p.id, 'cantidad': 5000, 'motivo': 'Roto',
      });
      expect(demasiado.estado, 409);
      expect(demasiado.error, contains('Solo hay 2'));
      expect(srv.stock(p), 2000);
    });

    test('la merma repetida no descuenta dos veces', () async {
      final p = srv.crearProducto();
      srv.entrada(p, 5000);
      final cuerpo = {'id': nuevoId(), 'productoId': p.id, 'cantidad': 1000, 'motivo': 'Roto'};
      await srv.pedir('POST', Rutas.mermas, como: srv.admin, cuerpo: cuerpo);
      await srv.pedir('POST', Rutas.mermas, como: srv.admin, cuerpo: cuerpo);
      expect(srv.stock(p), 4000);
    });
  });

  group('Ajuste por conteo (RF-12)', () {
    test('si hay menos, descuenta la diferencia', () async {
      final p = srv.crearProducto();
      srv.entrada(p, 10000, vence: enDias(30));
      final r = await srv.pedir('POST', Rutas.ajustes, como: srv.reponedor, cuerpo: {
        'id': nuevoId(), 'productoId': p.id, 'cantidadContada': 7000, 'motivo': 'Conteo semanal',
      });
      expect(r.estado, 201, reason: '$r');
      expect(r.json['producto']['stock'], 7000);
      expect((r.json['movimientos'] as List).single['cantidad'], -3000);
    });

    test('si hay más, crea un lote de ajuste', () {
      final p = srv.crearProducto();
      srv.entrada(p, 2000);
      final movs = srv.servicios.stock.registrarAjuste(
        SolicitudAjuste(id: nuevoId(), productoId: p.id, cantidadContada: 5000, motivo: 'Conteo'),
        srv.admin,
      );
      expect(movs.single.cantidad, 3000);
      expect(movs.single.tipo, TipoMovimiento.ajuste);
      expect(srv.stock(p), 5000);
    });

    test('si coincide, avisa que no hay nada que ajustar', () async {
      final p = srv.crearProducto();
      srv.entrada(p, 2000);
      final r = await srv.pedir('POST', Rutas.ajustes, como: srv.admin, cuerpo: {
        'id': nuevoId(), 'productoId': p.id, 'cantidadContada': 2000, 'motivo': 'Conteo',
      });
      expect(r.estado, 409);
    });
  });

  test('historial completo: quién, qué, cuánto y cuándo (RF-13)', () async {
    final p = srv.crearProducto();
    srv.entrada(p, 10000);
    srv.servicios.stock.registrarMerma(
        SolicitudMerma(id: nuevoId(), productoId: p.id, cantidad: 1000, motivo: 'Roto'), srv.reponedor);
    final r = await srv.pedir('GET', '${Rutas.productos}/${p.id}/movimientos', como: srv.cajero);
    expect(r.estado, 200);
    final h = r.lista;
    expect(h, hasLength(2));
    expect(h.first['tipo'], 'MERMA'); // el más reciente primero
    expect(h.first['usuarioNombre'], 'Repo');
    expect(h.first['motivo'], 'Roto');
    expect(h.last['tipo'], 'ENTRADA');
  });

  test('el detalle del producto incluye sus lotes en orden de vencimiento', () async {
    final p = srv.crearProducto();
    srv.entrada(p, 1000, vence: enDias(40));
    srv.entrada(p, 1000, vence: enDias(10));
    final r = await srv.pedir('GET', '${Rutas.productos}/${p.id}', como: srv.reponedor);
    final lotes = r.json['lotes'] as List;
    expect(lotes.map((l) => l['fechaVencimiento']), [enDias(10), enDias(40)]);
    expect(r.json['producto']['proximoVencimiento'], enDias(10));
  });
}
