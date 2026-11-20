import 'dart:math';

import 'package:mino_shared/mino_shared.dart';

import 'catalogo_demo.dart';
import 'servicios.dart';

/// Usuarios de prueba (RF-31). Los PIN se muestran al cargar la demo.
const usuariosDemo = [
  ('Administrador', Rol.admin, '1234'),
  ('Carla Cajera', Rol.cajero, '1111'),
  ('Rubén Reponedor', Rol.reponedor, '2222'),
];

class ResumenDemo {
  int productos = 0;
  int lotes = 0;
  int categorias = 0;
  int proveedores = 0;
  int conStockBajo = 0;
  int porVencer = 0;
  int vencidos = 0;
  final usuariosCreados = <(String, Rol, String)>[];
  final usuariosExistentes = <String>[];
}

/// Carga categorías, proveedores, ~300 productos con lotes y 3 usuarios.
///
/// Usa una semilla fija: cada vez que se carga salen los mismos productos y
/// cantidades (las fechas se calculan desde [hoy]).
ResumenDemo cargarDatosDemo(Servicios s, {DateTime? hoy, int semilla = 2026}) {
  final repos = s.repos;
  if (repos.productos.listar(hastaFecha: '9999-12-31', limite: 1, incluirInactivos: true).total > 0) {
    throw StateError('La base de datos ya tiene productos. '
        'Usa --reiniciar para borrarla y cargar la demo desde cero.');
  }
  final azar = Random(semilla);
  final fechaHoy = hoy ?? DateTime.now();
  final resumen = ResumenDemo();

  repos.bd.transaccion(() {
    // Usuarios
    for (final (nombre, rol, pin) in usuariosDemo) {
      if (repos.usuarios.existeNombre(nombre)) {
        resumen.usuariosExistentes.add(nombre);
      } else {
        s.usuarios.crear(nombre: nombre, rol: rol, pin: pin);
        resumen.usuariosCreados.add((nombre, rol, pin));
      }
    }
    final admin = repos.usuarios.listar(soloActivos: true).firstWhere((u) => u.rol == Rol.admin);

    // Categorías
    final categorias = <String, String>{};
    for (final nombre in categoriasDemo) {
      final existente = repos.categorias.buscarPorNombre(nombre);
      if (existente != null) {
        categorias[nombre] = existente.id;
      } else {
        final c = Categoria(id: nuevoId(), nombre: nombre, actualizadoEn: ahoraIso());
        repos.categorias.crear(c);
        categorias[nombre] = c.id;
        resumen.categorias++;
      }
    }

    // Proveedores
    final proveedores = <String>[];
    for (final (nombre, telefono) in proveedoresDemo) {
      final p = Proveedor(id: nuevoId(), nombre: nombre, telefono: telefono, actualizadoEn: ahoraIso());
      repos.proveedores.crear(p);
      proveedores.add(p.id);
      resumen.proveedores++;
    }
    String proveedorDe(String categoria) => switch (categoria) {
          'Bebidas' => proveedores[1],
          'Lácteos' || 'Embutidos' => proveedores[2],
          'Limpieza' || 'Cuidado personal' => proveedores[3],
          'Panadería' => proveedores[4],
          'Frutas y verduras' => proveedores[5],
          _ => proveedores[0],
        };

    // Productos y lotes
    final codigos = <String>{};
    String codigoNuevo() {
      while (true) {
        final base = '775${List.generate(9, (_) => azar.nextInt(10)).join()}';
        final c = '$base${digitoControlEan13(base)}';
        if (codigos.add(c)) return c;
      }
    }

    for (final d in catalogoDemo) {
      for (final variante in d.variantes) {
        for (final (tamano, precioVenta) in d.tamanos) {
          final nombre = [d.nombre, variante, tamano]
              .where((t) => t.isNotEmpty && t != 'und')
              .join(' ');
          final margen = 0.68 + azar.nextDouble() * 0.17; // compra = 68%–85% de la venta
          // Redondeado hacia abajo a 10 céntimos (o a 1 céntimo si es muy barato).
          final redondeo = precioVenta >= 100 ? 10 : 1;
          final precioCompra = (precioVenta * margen / redondeo).floor() * redondeo;
          final minimo = d.minimo * milesimasPorUnidad;

          final producto = Producto(
            id: nuevoId(),
            codigoBarras: d.sinCodigo ? null : codigoNuevo(),
            nombre: nombre,
            categoriaId: categorias[d.categoria],
            unidad: d.unidad,
            precioCompra: precioCompra,
            precioVenta: precioVenta,
            stockMinimo: minimo,
            proveedorId: proveedorDe(d.categoria),
            actualizadoEn: ahoraIso(),
          );
          repos.productos.crear(producto);
          resumen.productos++;

          // ~10 % con stock bajo; el resto con 1.5 a 5 veces el mínimo.
          final bajo = azar.nextDouble() < 0.10;
          final total = bajo
              ? (minimo * azar.nextDouble()).round()
              : (minimo * (1.5 + azar.nextDouble() * 3.5)).round();
          if (bajo) resumen.conStockBajo++;

          final cantidadLotes = bajo || total < 3 * milesimasPorUnidad ? 1 : 1 + azar.nextInt(3);
          final cantidades = _repartir(total, cantidadLotes, d.unidad, azar);

          // Escenario de vencimiento del lote más próximo.
          final sorteo = azar.nextDouble();
          for (var i = 0; i < cantidades.length; i++) {
            if (cantidades[i] <= 0) continue;
            String? vence;
            if (d.vidaUtilDias != null) {
              final vida = d.vidaUtilDias!;
              var dias = (vida * (0.3 + azar.nextDouble() * 0.7)).round() + i * (vida ~/ 4);
              if (i == 0 && sorteo < 0.04) {
                dias = -1 - azar.nextInt(5); // ya vencido
                resumen.vencidos++;
              } else if (i == 0 && sorteo < 0.16) {
                dias = 1 + azar.nextInt(6); // vence esta semana
                resumen.porVencer++;
              }
              vence = fechaATexto(fechaHoy.add(Duration(days: max(dias, -30))));
            }
            s.stock.registrarEntrada(
              SolicitudEntrada(
                id: nuevoId(),
                productoId: producto.id,
                cantidad: cantidades[i],
                fechaVencimiento: vence,
                precioCompra: precioCompra,
                proveedorId: producto.proveedorId,
              ),
              admin,
              motivo: 'Datos de demostración',
            );
            resumen.lotes++;
          }
        }
      }
    }
  });
  return resumen;
}

/// Reparte [total] en [partes] cantidades. Para unidades enteras redondea a
/// unidades completas; para kg/litro, a cuartos de kilo.
List<int> _repartir(int total, int partes, Unidad unidad, Random azar) {
  final paso = unidad.admiteDecimales ? 250 : milesimasPorUnidad;
  final enPasos = (total / paso).round();
  if (partes == 1) return [enPasos * paso];
  final resultado = <int>[];
  var restante = enPasos;
  for (var i = 0; i < partes - 1; i++) {
    final parte = restante == 0 ? 0 : azar.nextInt(restante + 1);
    resultado.add(parte * paso);
    restante -= parte;
  }
  resultado.add(restante * paso);
  return resultado;
}
