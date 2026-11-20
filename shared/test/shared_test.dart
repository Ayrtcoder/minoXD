import 'package:mino_shared/mino_shared.dart';
import 'package:test/test.dart';

void main() {
  group('Dinero', () {
    test('formatea céntimos como soles', () {
      expect(formatearSoles(1250), 'S/ 12.50');
      expect(formatearSoles(5), 'S/ 0.05');
      expect(formatearSoles(0), 'S/ 0.00');
      expect(formatearSoles(125000), 'S/ 1,250.00');
      expect(formatearSoles(-300), '-S/ 3.00');
    });

    test('lee montos escritos de varias formas', () {
      expect(leerSoles('12.5'), 1250);
      expect(leerSoles('12,50'), 1250);
      expect(leerSoles('S/ 3.20'), 320);
      expect(leerSoles('s/.3'), 300);
      expect(leerSoles('1,250.00'), 125000);
      expect(leerSoles('1.250,00'), 125000);
      expect(leerSoles(''), isNull);
      expect(leerSoles('abc'), isNull);
      expect(leerSoles('1.234'), isNull); // tres decimales: ambiguo
      expect(leerSoles('-5'), isNull);
    });

    test('calcula el margen de ganancia', () {
      final m = calcularMargen(precioCompra: 200, precioVenta: 250);
      expect(m.centimos, 50);
      expect(m.porcentaje, 25);
      expect(calcularMargen(precioCompra: 0, precioVenta: 100).porcentaje, isNull);
    });
  });

  group('Cantidades', () {
    test('formatea milésimas', () {
      expect(formatearCantidad(5000), '5');
      expect(formatearCantidad(250, Unidad.kg), '0.25 kg');
      expect(formatearCantidad(1500), '1.5');
      expect(formatearCantidad(-2000), '-2');
    });

    test('lee cantidades', () {
      expect(leerCantidad('5'), 5000);
      expect(leerCantidad('0,250'), 250);
      expect(leerCantidad('1.5', permitirDecimales: false), isNull);
      expect(leerCantidad('2.0', permitirDecimales: false), 2000);
      expect(leerCantidad('-1'), isNull);
    });
  });

  group('Fechas', () {
    test('lee fechas ISO y del formato peruano', () {
      expect(leerFecha('2026-12-31'), '2026-12-31');
      expect(leerFecha('31/12/2026'), '2026-12-31');
      expect(leerFecha('5/1/2027'), '2027-01-05');
      expect(leerFecha('31/02/2026'), isNull);
      expect(leerFecha('mañana'), isNull);
    });

    test('cuenta días hasta una fecha', () {
      final hoy = DateTime(2026, 11, 20);
      expect(diasHasta('2026-11-27', hoy: hoy), 7);
      expect(diasHasta('2026-11-19', hoy: hoy), -1);
    });
  });

  group('Códigos', () {
    test('genera códigos internos EAN-13 válidos', () {
      final c = codigoInterno(1);
      expect(c, startsWith('2'));
      expect(c.length, 13);
      expect(esEan13Valido(c), isTrue);
      expect(esEan13Valido('7750885012345'), isFalse);
      expect(esEan13Valido('4006381333931'), isTrue); // EAN real conocido
    });
  });

  group('Permisos', () {
    test('el cajero no ve costos ni crea productos', () {
      expect(Rol.cajero.puede(Permiso.verCostos), isFalse);
      expect(Rol.cajero.puede(Permiso.crearProducto), isFalse);
      expect(Rol.cajero.puede(Permiso.registrarVentas), isTrue);
    });

    test('el reponedor registra entradas pero no cambia precios', () {
      expect(Rol.reponedor.puede(Permiso.registrarEntrada), isTrue);
      expect(Rol.reponedor.puede(Permiso.cambiarPrecios), isFalse);
      expect(Rol.reponedor.puede(Permiso.registrarVentas), isFalse);
    });

    test('el administrador puede todo', () {
      for (final p in Permiso.values) {
        expect(Rol.admin.puede(p), isTrue, reason: p.name);
      }
    });
  });

  test('Producto ida y vuelta por JSON', () {
    final p = Producto(
      id: nuevoId(),
      codigoBarras: '7751234567890',
      nombre: 'Inca Kola 500 ml',
      unidad: Unidad.unidad,
      precioCompra: 180,
      precioVenta: 250,
      stockMinimo: 6000,
      actualizadoEn: ahoraIso(),
      stock: 3000,
    );
    final copia = Producto.fromJson(p.toJson());
    expect(copia.nombre, p.nombre);
    expect(copia.precioCompra, 180);
    expect(copia.stockBajo, isTrue);
    expect(copia.margen!.centimos, 70);
  });
}
