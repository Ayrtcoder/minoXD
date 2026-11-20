import 'package:mino_shared/mino_shared.dart';

import '../error_api.dart';
import '../repositorios/repositorios.dart';

/// Stock por lotes (RF-10 a RF-13).
///
/// - Cada entrada de mercadería crea un lote.
/// - Cada salida descuenta primero del lote que vence antes (FEFO, RF-11).
/// - Cada cambio deja un movimiento con quién, qué, cuánto y cuándo.
/// - Si una solicitud llega dos veces (mismo `id`), no se duplica.
class ServicioStock {
  ServicioStock(this._repos);
  final Repositorios _repos;

  RepositorioInventario get _inv => _repos.inventario;

  Producto _productoActivo(String productoId) {
    final p = _repos.productos.buscar(productoId);
    if (p == null) throw const ErrorApi.noEncontrado('Producto no encontrado');
    if (!p.activo) {
      throw ErrorApi.conflicto('"${p.nombre}" está desactivado');
    }
    return p;
  }

  void _validarCantidad(int cantidad, Producto p, {bool permitirCero = false}) {
    if (cantidad < 0 || (!permitirCero && cantidad == 0)) {
      throw const ErrorApi.datosInvalidos('La cantidad debe ser mayor que cero');
    }
    if (!p.unidad.admiteDecimales && cantidad % milesimasPorUnidad != 0) {
      throw ErrorApi.datosInvalidos(
          '"${p.nombre}" se maneja por ${p.unidad.etiqueta.toLowerCase()}: '
          'la cantidad debe ser un número entero');
    }
  }

  String _motivo(String motivo) {
    final m = motivo.trim();
    if (m.isEmpty) throw const ErrorApi.datosInvalidos('Indica el motivo');
    if (m.length > 200) throw const ErrorApi.datosInvalidos('El motivo es muy largo');
    return m;
  }

  /// Entrada de mercadería: crea un lote nuevo y el stock sube.
  /// Si trae precio de compra, ese pasa a ser el precio de compra del producto.
  Lote registrarEntrada(SolicitudEntrada s, Usuario usuario, {String? motivo}) {
    return _repos.bd.transaccion(() {
      final repetido = _inv.buscarLote(s.id);
      if (repetido != null) return repetido;

      final p = _productoActivo(s.productoId);
      _validarCantidad(s.cantidad, p);

      String? vencimiento;
      if (s.fechaVencimiento != null && s.fechaVencimiento!.trim().isNotEmpty) {
        vencimiento = leerFecha(s.fechaVencimiento!);
        if (vencimiento == null) {
          throw const ErrorApi.datosInvalidos('Fecha de vencimiento no válida');
        }
      }
      if (s.precioCompra != null && s.precioCompra! < 0) {
        throw const ErrorApi.datosInvalidos('El precio de compra no puede ser negativo');
      }
      if (s.proveedorId != null && _repos.proveedores.buscar(s.proveedorId!) == null) {
        throw const ErrorApi.datosInvalidos('Proveedor no encontrado');
      }

      final ahora = ahoraIso();
      final lote = Lote(
        id: s.id,
        productoId: p.id,
        cantidadInicial: s.cantidad,
        cantidadActual: s.cantidad,
        fechaVencimiento: vencimiento,
        precioCompra: s.precioCompra ?? p.precioCompra,
        proveedorId: s.proveedorId,
        fechaIngreso: ahora,
        actualizadoEn: ahora,
      );
      _inv.crearLote(lote);
      _inv.crearMovimiento(
        Movimiento(
          id: nuevoId(),
          productoId: p.id,
          loteId: lote.id,
          tipo: TipoMovimiento.entrada,
          cantidad: s.cantidad,
          motivo: motivo ?? 'Entrada de mercadería',
          usuarioId: usuario.id,
          fecha: ahora,
        ),
        operacionId: s.id,
      );
      if (s.precioCompra != null && s.precioCompra != p.precioCompra) {
        _repos.productos.actualizarPrecioCompra(p.id, s.precioCompra!);
      }
      return lote;
    });
  }

  /// Merma, vencido, roto o consumo interno. Sin lote indicado, sale primero
  /// del que vence antes. No deja el stock en negativo.
  List<Movimiento> registrarMerma(SolicitudMerma s, Usuario usuario) {
    return _repos.bd.transaccion(() {
      final repetidos = _inv.movimientosDeOperacion(s.id);
      if (repetidos.isNotEmpty) return repetidos;

      final p = _productoActivo(s.productoId);
      _validarCantidad(s.cantidad, p);
      final motivo = _motivo(s.motivo);

      if (s.loteId != null) {
        final lote = _inv.buscarLote(s.loteId!);
        if (lote == null || lote.productoId != p.id) {
          throw const ErrorApi.datosInvalidos('El lote no es de este producto');
        }
        if (lote.cantidadActual < s.cantidad) {
          throw ErrorApi.conflicto('En ese lote solo quedan '
              '${formatearCantidad(lote.cantidadActual, p.unidad)}');
        }
        return _salidaDeLote(lote, s.cantidad, TipoMovimiento.merma, motivo,
            usuario, s.id);
      }

      if (p.stock < s.cantidad) {
        throw ErrorApi.conflicto(
            'Solo hay ${formatearCantidad(p.stock, p.unidad)} de "${p.nombre}"');
      }
      return descontarFefo(
        productoId: p.id,
        cantidad: s.cantidad,
        tipo: TipoMovimiento.merma,
        motivo: motivo,
        usuario: usuario,
        operacionId: s.id,
      );
    });
  }

  /// Ajuste por conteo: el usuario dice cuánto hay en realidad.
  /// Si hay menos, se descuenta (FEFO); si hay más, se crea un lote de ajuste.
  List<Movimiento> registrarAjuste(SolicitudAjuste s, Usuario usuario) {
    return _repos.bd.transaccion(() {
      final repetidos = _inv.movimientosDeOperacion(s.id);
      if (repetidos.isNotEmpty) return repetidos;

      final p = _productoActivo(s.productoId);
      _validarCantidad(s.cantidadContada, p, permitirCero: true);
      final motivo = _motivo(s.motivo);
      final diferencia = s.cantidadContada - p.stock;

      if (diferencia == 0) {
        throw const ErrorApi.conflicto(
            'El conteo coincide con el stock: no hay nada que ajustar');
      }
      if (diferencia < 0) {
        return descontarFefo(
          productoId: p.id,
          cantidad: -diferencia,
          tipo: TipoMovimiento.ajuste,
          motivo: motivo,
          usuario: usuario,
          operacionId: s.id,
        );
      }

      final ahora = ahoraIso();
      final lote = Lote(
        id: nuevoId(),
        productoId: p.id,
        cantidadInicial: diferencia,
        cantidadActual: diferencia,
        precioCompra: p.precioCompra,
        fechaIngreso: ahora,
        actualizadoEn: ahora,
      );
      _inv.crearLote(lote);
      final m = Movimiento(
        id: nuevoId(),
        productoId: p.id,
        loteId: lote.id,
        tipo: TipoMovimiento.ajuste,
        cantidad: diferencia,
        motivo: motivo,
        usuarioId: usuario.id,
        fecha: ahora,
      );
      _inv.crearMovimiento(m, operacionId: s.id);
      return [m];
    });
  }

  /// Descuenta [cantidad] repartiéndola entre los lotes, primero el que vence
  /// antes (RF-11). Crea un movimiento por cada lote tocado.
  ///
  /// Las ventas (Fase 2) también pasarán por aquí, pero con stock negativo
  /// permitido, porque una venta nunca se rechaza (RF-19).
  List<Movimiento> descontarFefo({
    required String productoId,
    required int cantidad,
    required TipoMovimiento tipo,
    required String motivo,
    required Usuario usuario,
    required String operacionId,
  }) {
    return _repos.bd.transaccion(() {
      final lotes = _inv.lotesConStock(productoId).where((l) => l.cantidadActual > 0).toList();
      final movimientos = <Movimiento>[];
      var pendiente = cantidad;

      for (final lote in lotes) {
        if (pendiente == 0) break;
        final sale = pendiente < lote.cantidadActual ? pendiente : lote.cantidadActual;
        movimientos.addAll(_salidaDeLote(lote, sale, tipo, motivo, usuario, operacionId));
        pendiente -= sale;
      }

      if (pendiente > 0) throw const ErrorApi.conflicto('No hay suficiente stock');
      return movimientos;
    });
  }

  List<Movimiento> _salidaDeLote(Lote lote, int cantidad, TipoMovimiento tipo,
      String motivo, Usuario usuario, String operacionId) {
    _inv.cambiarCantidadLote(lote.id, -cantidad);
    final m = Movimiento(
      id: nuevoId(),
      productoId: lote.productoId,
      loteId: lote.id,
      tipo: tipo,
      cantidad: -cantidad,
      motivo: motivo,
      usuarioId: usuario.id,
      fecha: ahoraIso(),
    );
    _inv.crearMovimiento(m, operacionId: operacionId);
    return [m];
  }
}
