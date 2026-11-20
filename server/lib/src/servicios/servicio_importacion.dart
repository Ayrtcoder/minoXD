import 'package:mino_shared/mino_shared.dart';

import '../error_api.dart';
import '../repositorios/repositorios.dart';
import 'lector_csv.dart';
import 'servicio_stock.dart';

/// Importación de productos desde CSV (RF-30).
///
/// Columnas: código, nombre, categoría, unidad, precio de compra, precio de
/// venta, stock inicial, fecha de vencimiento y stock mínimo. Los nombres de
/// las columnas pueden escribirse con o sin tildes, mayúsculas o espacios.
///
/// Primero se pide la vista previa ([analizar]); al confirmar ([importar]) se
/// crean solo las filas válidas, todo en una transacción.
class ServicioImportacion {
  ServicioImportacion(this._repos, this._stock);
  final Repositorios _repos;
  final ServicioStock _stock;

  static const maxFilas = 10000;

  /// Nombres aceptados para cada columna (ya normalizados).
  static const _columnas = {
    'codigo': ['codigo', 'codigo de barras', 'codigo barras', 'cod', 'ean'],
    'nombre': ['nombre', 'producto', 'descripcion'],
    'categoria': ['categoria', 'rubro'],
    'unidad': ['unidad', 'unidad de medida', 'um'],
    'precio_compra': ['precio de compra', 'precio compra', 'costo', 'p compra'],
    'precio_venta': ['precio de venta', 'precio venta', 'precio', 'p venta', 'pvp'],
    'stock_inicial': ['stock inicial', 'stock', 'cantidad'],
    'fecha_vencimiento': ['fecha de vencimiento', 'fecha vencimiento', 'vencimiento', 'vence'],
    'stock_minimo': ['stock minimo', 'minimo'],
  };
  static const _obligatorias = ['nombre', 'precio_compra', 'precio_venta'];

  ResultadoImportacion analizar(List<int> bytes) => _analizar(bytes).resultado;

  ResultadoImportacion importar(List<int> bytes, Usuario usuario) {
    final analisis = _analizar(bytes);
    if (analisis.filas.isEmpty) {
      throw ErrorApi.datosInvalidos(analisis.resultado.errores.isEmpty
          ? 'El archivo no tiene productos válidos'
          : 'No hay filas válidas para importar. ${analisis.resultado.errores.first}');
    }

    var creados = 0;
    _repos.bd.transaccion(() {
      for (final f in analisis.filas) {
        final categoriaId = _categoriaId(f.categoria);
        final codigo = f.codigo ?? _codigoInternoLibre();
        final id = nuevoId();
        _repos.productos.crear(Producto(
          id: id,
          codigoBarras: codigo,
          nombre: f.nombre,
          categoriaId: categoriaId,
          unidad: f.unidad,
          precioCompra: f.precioCompra,
          precioVenta: f.precioVenta,
          stockMinimo: f.stockMinimo,
          actualizadoEn: ahoraIso(),
        ));
        if (f.stockInicial > 0) {
          _stock.registrarEntrada(
            SolicitudEntrada(
              id: nuevoId(),
              productoId: id,
              cantidad: f.stockInicial,
              fechaVencimiento: f.fechaVencimiento,
              precioCompra: f.precioCompra,
            ),
            usuario,
            motivo: 'Importación CSV',
          );
        }
        creados++;
      }
    });

    final r = analisis.resultado;
    return ResultadoImportacion(
      filasLeidas: r.filasLeidas,
      validas: r.validas,
      errores: r.errores,
      importadas: creados,
    );
  }

  String _categoriaId(String nombre) {
    final existente = _repos.categorias.buscarPorNombre(nombre);
    if (existente != null) return existente.id;
    final c = Categoria(id: nuevoId(), nombre: nombre, actualizadoEn: ahoraIso());
    _repos.categorias.crear(c);
    return c.id;
  }

  String _codigoInternoLibre() {
    while (true) {
      final c = codigoInterno(
          _repos.configuracion.tomarSiguiente(ClavesConfig.siguienteCodigoInterno));
      if (!_repos.productos.existeCodigo(c)) return c;
    }
  }

  ({ResultadoImportacion resultado, List<_Fila> filas}) _analizar(List<int> bytes) {
    final todas = leerCsv(bytes);
    ResultadoImportacion soloError(String m) => ResultadoImportacion(
        filasLeidas: 0, validas: const [], errores: [ErrorImportacion(0, m)]);

    if (todas.isEmpty) return (resultado: soloError('El archivo está vacío'), filas: []);

    // Cabecera → posición de cada columna.
    final posiciones = <String, int>{};
    for (var i = 0; i < todas.first.length; i++) {
      final nombre = normalizarTexto(todas.first[i].replaceAll(RegExp(r'[_\-./()]'), ' '));
      for (final MapEntry(key: clave, value: sinonimos) in _columnas.entries) {
        if (sinonimos.contains(nombre) && !posiciones.containsKey(clave)) {
          posiciones[clave] = i;
        }
      }
    }
    final faltan = _obligatorias.where((c) => !posiciones.containsKey(c)).toList();
    if (faltan.isNotEmpty) {
      return (
        resultado: soloError('Faltan columnas en la primera fila: '
            '${faltan.map((c) => c.replaceAll('_', ' ')).join(', ')}. '
            'Se esperan: codigo, nombre, categoria, unidad, precio_compra, '
            'precio_venta, stock_inicial, fecha_vencimiento, stock_minimo'),
        filas: <_Fila>[],
      );
    }

    final datos = todas.skip(1).toList();
    if (datos.length > maxFilas) {
      return (resultado: soloError('El archivo tiene más de $maxFilas filas'), filas: <_Fila>[]);
    }

    final errores = <ErrorImportacion>[];
    final filas = <_Fila>[];
    final codigosVistos = <String, int>{};
    var filasLeidas = 0;

    for (var i = 0; i < datos.length; i++) {
      final numero = i + 2; // la fila 1 es la cabecera
      final celdas = datos[i];
      if (celdas.every((c) => c.trim().isEmpty)) continue;
      filasLeidas++;

      String celda(String clave) {
        final pos = posiciones[clave];
        return pos == null || pos >= celdas.length ? '' : celdas[pos].trim();
      }

      final erroresFila = <String>[];

      final nombre = celda('nombre').replaceAll(RegExp(r'\s+'), ' ');
      if (nombre.length < 2) erroresFila.add('falta el nombre');

      final codigoTexto = celda('codigo');
      String? codigo;
      if (codigoTexto.isNotEmpty) {
        codigo = _normalizarCodigoExcel(codigoTexto);
        if (!RegExp(r'^[0-9A-Za-z\-]{3,32}$').hasMatch(codigo)) {
          erroresFila.add('código "$codigoTexto" no válido');
        } else if (codigosVistos.containsKey(codigo)) {
          erroresFila.add('código $codigo repetido (también en la fila ${codigosVistos[codigo]})');
        } else {
          codigosVistos[codigo] = numero;
          final existente = _repos.productos.buscarPorCodigo(codigo);
          if (existente != null) {
            erroresFila.add('el código $codigo ya existe ("${existente.nombre}")');
          }
        }
      }

      final unidad = Unidad.interpretar(celda('unidad'));
      if (unidad == null) erroresFila.add('unidad "${celda('unidad')}" no reconocida');

      int? precio(String clave, String nombreCampo) {
        final t = celda(clave);
        if (t.isEmpty) {
          erroresFila.add('$nombreCampo vacío');
          return null;
        }
        final v = leerSoles(t);
        if (v == null) erroresFila.add('$nombreCampo "$t" no válido');
        return v;
      }

      final precioCompra = precio('precio_compra', 'precio de compra');
      final precioVenta = precio('precio_venta', 'precio de venta');

      int cantidad(String clave, String nombreCampo) {
        final t = celda(clave);
        if (t.isEmpty) return 0;
        final v = leerCantidad(t, permitirDecimales: unidad?.admiteDecimales ?? true);
        if (v == null) {
          erroresFila.add(leerCantidad(t) != null
              ? '$nombreCampo "$t" debe ser un número entero (se vende por ${unidad!.etiqueta.toLowerCase()})'
              : '$nombreCampo "$t" no válido');
          return 0;
        }
        return v;
      }

      final stockInicial = cantidad('stock_inicial', 'stock inicial');
      final stockMinimo = cantidad('stock_minimo', 'stock mínimo');

      String? vencimiento;
      final textoFecha = celda('fecha_vencimiento');
      if (textoFecha.isNotEmpty) {
        vencimiento = leerFecha(textoFecha);
        if (vencimiento == null) {
          erroresFila.add('fecha "$textoFecha" no válida (usa dd/mm/aaaa)');
        }
      }

      if (erroresFila.isNotEmpty) {
        errores.add(ErrorImportacion(numero, erroresFila.join('; ')));
        continue;
      }

      final categoria = celda('categoria').isEmpty ? 'Sin categoría' : celda('categoria');
      filas.add(_Fila(
        numero: numero,
        codigo: codigo,
        nombre: nombre,
        categoria: categoria,
        unidad: unidad!,
        precioCompra: precioCompra!,
        precioVenta: precioVenta!,
        stockInicial: stockInicial,
        stockMinimo: stockMinimo,
        fechaVencimiento: vencimiento,
      ));
    }

    if (filasLeidas == 0) {
      errores.add(const ErrorImportacion(0, 'El archivo no tiene filas de productos'));
    }

    return (
      resultado: ResultadoImportacion(
        filasLeidas: filasLeidas,
        validas: [
          for (final f in filas)
            FilaImportacion(
              numeroFila: f.numero,
              codigo: f.codigo,
              nombre: f.nombre,
              categoria: f.categoria,
              precioVenta: f.precioVenta,
              stockInicial: f.stockInicial,
            ),
        ],
        errores: errores,
      ),
      filas: filas,
    );
  }

  /// Excel convierte códigos largos en "7,75123E+12" o les agrega ".0".
  /// Aquí se arregla lo que se pueda; la notación científica no tiene arreglo
  /// (perdió dígitos) y se rechaza como código no válido.
  String _normalizarCodigoExcel(String c) {
    final sinEspacios = c.replaceAll(' ', '');
    final m = RegExp(r'^(\d+)[.,]0+$').firstMatch(sinEspacios);
    return m != null ? m.group(1)! : sinEspacios;
  }
}

class _Fila {
  _Fila({
    required this.numero,
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.unidad,
    required this.precioCompra,
    required this.precioVenta,
    required this.stockInicial,
    required this.stockMinimo,
    required this.fechaVencimiento,
  });

  final int numero;
  final String? codigo;
  final String nombre;
  final String categoria;
  final Unidad unidad;
  final int precioCompra;
  final int precioVenta;
  final int stockInicial;
  final int stockMinimo;
  final String? fechaVencimiento;
}
