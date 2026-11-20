import 'package:mino_shared/mino_shared.dart';
import 'package:test/test.dart';

import 'ayudantes.dart';

void main() {
  late ServidorDePrueba srv;
  setUp(() => srv = ServidorDePrueba());
  tearDown(() => srv.cerrar());

  Future<List<String>> buscar(String consulta) async {
    final r = await srv.pedir('GET', '${Rutas.productos}?$consulta', como: srv.cajero);
    expect(r.estado, 200);
    return [for (final p in r.json['productos'] as List) p['nombre'] as String];
  }

  test('crea un producto con todos sus datos (RF-01)', () async {
    final cat = await srv.pedir('POST', Rutas.categorias, como: srv.admin, cuerpo: {'nombre': 'Bebidas'});
    final r = await srv.pedir('POST', Rutas.productos, como: srv.admin, cuerpo: {
      'nombre': '  Inca   Kola 1 L ',
      'codigoBarras': '7751234567893',
      'categoriaId': cat.json['id'],
      'unidad': 'UNIDAD',
      'precioCompra': 320,
      'precioVenta': 450,
      'stockMinimo': 6000,
    });
    expect(r.estado, 201, reason: '$r');
    expect(r.json['nombre'], 'Inca Kola 1 L');
    expect(r.json['categoriaNombre'], 'Bebidas');
    expect(r.json['stock'], 0);
  });

  test('el código de barras es único', () async {
    srv.crearProducto(codigo: '7750000000017');
    final r = await srv.pedir('POST', Rutas.productos,
        como: srv.admin, cuerpo: {'nombre': 'Otro', 'codigoBarras': '7750000000017'});
    expect(r.estado, 409);
    expect(r.error, contains('Inca Kola'));
  });

  test('busca sin importar tildes ni mayúsculas (RF-02)', () async {
    srv.crearProducto(nombre: 'Azúcar rubia 1 kg', codigo: '111');
    srv.crearProducto(nombre: 'Leche evaporada', codigo: '222');
    expect(await buscar('texto=AZUCAR'), ['Azúcar rubia 1 kg']);
    expect(await buscar('texto=rubia azu'), ['Azúcar rubia 1 kg']);
    expect(await buscar('texto=222'), ['Leche evaporada']);
    expect(await buscar('texto=xyz'), isEmpty);
  });

  test('busca por categoría', () async {
    final cat = await srv.pedir('POST', Rutas.categorias, como: srv.admin, cuerpo: {'nombre': 'Lácteos'});
    await srv.pedir('POST', Rutas.productos,
        como: srv.admin, cuerpo: {'nombre': 'Yogurt fresa', 'categoriaId': cat.json['id']});
    srv.crearProducto(nombre: 'Detergente', codigo: '333');
    expect(await buscar('texto=lacteos'), ['Yogurt fresa']);
    expect(await buscar('categoriaId=${cat.json['id']}'), ['Yogurt fresa']);
  });

  test('filtra stock bajo y por vencer', () async {
    final bajo = srv.crearProducto(nombre: 'Poco stock', codigo: '101', stockMinimo: 5000);
    srv.entrada(bajo, 2000, vence: enDias(90));
    final bien = srv.crearProducto(nombre: 'Mucho stock', codigo: '102', stockMinimo: 5000);
    srv.entrada(bien, 20000, vence: enDias(3));
    final vencido = srv.crearProducto(nombre: 'Vencido', codigo: '103', stockMinimo: 0);
    srv.entrada(vencido, 1000, vence: enDias(-2));

    expect(await buscar('filtro=stock_bajo'), ['Poco stock']);
    // Ordenados por vencimiento: primero el ya vencido.
    expect(await buscar('filtro=por_vencer'), ['Vencido', 'Mucho stock']);
  });

  test('desactivar en lugar de borrar (RF-05)', () async {
    final p = srv.crearProducto();
    final r = await srv.pedir('PUT', '${Rutas.productos}/${p.id}', como: srv.admin, cuerpo: {'activo': false});
    expect(r.json['activo'], false);
    expect(await buscar('texto=inca'), isEmpty);
    final conInactivos = await srv.pedir('GET', '${Rutas.productos}?texto=inca&inactivos=1', como: srv.admin);
    expect(conInactivos.json['total'], 1);
  });

  test('genera códigos internos únicos para productos sin código (RF-06)', () async {
    final a = await srv.pedir('POST', Rutas.codigoInterno, como: srv.reponedor);
    final b = await srv.pedir('POST', Rutas.codigoInterno, como: srv.reponedor);
    expect(a.json['codigo'], isNot(b.json['codigo']));
    expect(esEan13Valido(a.json['codigo'] as String), isTrue);
    expect(a.json['codigo'], startsWith('2'));
  });

  test('busca por código escaneado; 404 si no existe (RF-07, RF-08)', () async {
    srv.crearProducto(codigo: '7750000000017');
    final ok = await srv.pedir('GET', '${Rutas.productoPorCodigo}/7750000000017', como: srv.cajero);
    expect(ok.estado, 200);
    expect(ok.json['nombre'], 'Inca Kola 500 ml');
    final no = await srv.pedir('GET', '${Rutas.productoPorCodigo}/7750000000999', como: srv.cajero);
    expect(no.estado, 404);
  });

  test('sube y descarga la foto del producto', () async {
    final p = srv.crearProducto();
    final jpg = [0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4];
    final r = await srv.pedir('PUT', '${Rutas.productos}/${p.id}/foto', como: srv.reponedor, bytes: jpg);
    expect(r.estado, 200, reason: '$r');
    final foto = r.json['foto'] as String;
    final f = await srv.pedir('GET', '${Rutas.fotos}/$foto', como: srv.cajero);
    expect(f.estado, 200);

    final mala = await srv.pedir('PUT', '${Rutas.productos}/${p.id}/foto',
        como: srv.reponedor, bytes: [1, 2, 3, 4, 5]);
    expect(mala.estado, 400);
    final trampa = await srv.pedir('GET', '${Rutas.fotos}/..%2Fmino.db', como: srv.cajero);
    expect(trampa.estado, 404);
  });

  group('Categorías (RF-03)', () {
    test('crea, renombra y no permite nombres repetidos', () async {
      final r = await srv.pedir('POST', Rutas.categorias, como: srv.admin, cuerpo: {'nombre': 'Bebidas'});
      expect(r.estado, 201);
      final dup = await srv.pedir('POST', Rutas.categorias, como: srv.admin, cuerpo: {'nombre': 'bebidas'});
      expect(dup.estado, 409);
      final ren = await srv.pedir('PUT', '${Rutas.categorias}/${r.json['id']}',
          como: srv.admin, cuerpo: {'nombre': 'Bebidas y jugos'});
      expect(ren.json['nombre'], 'Bebidas y jugos');
    });

    test('no se borra una categoría en uso', () async {
      final c = await srv.pedir('POST', Rutas.categorias, como: srv.admin, cuerpo: {'nombre': 'Snacks'});
      final id = c.json['id'];
      await srv.pedir('POST', Rutas.productos, como: srv.admin, cuerpo: {'nombre': 'Papitas', 'categoriaId': id});
      expect((await srv.pedir('DELETE', '${Rutas.categorias}/$id', como: srv.admin)).estado, 409);
    });

    test('solo el administrador las gestiona', () async {
      final r = await srv.pedir('POST', Rutas.categorias, como: srv.reponedor, cuerpo: {'nombre': 'X'});
      expect(r.estado, 403);
    });
  });
}
