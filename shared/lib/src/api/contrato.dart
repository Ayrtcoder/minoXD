/// Contrato entre la app y el servidor: rutas, mDNS y formatos de petición.
///
/// Todas las respuestas son JSON. Los errores llegan como `{"error": "mensaje"}`
/// con el código HTTP correspondiente (400, 401, 403, 404, 409).
library;

/// Tipo de servicio que anuncia el servidor por mDNS (lo busca la app con bonsoir).
const tipoServicioMdns = '_mino._tcp';
const nombreServicioMdns = 'Servidor Mino';
const puertoPorDefecto = 8080;

/// Valor de "app" en la respuesta de /api/salud, para confirmar que la IP
/// ingresada realmente es un servidor Mino.
const identificadorApp = 'mino';

abstract final class Rutas {
  // Públicas (sin token)
  static const salud = '/api/salud';
  static const usuariosLogin = '/api/sesion/usuarios';
  static const login = '/api/sesion/login';

  // Requieren token
  static const yo = '/api/sesion/yo';
  static const usuarios = '/api/usuarios';
  static const categorias = '/api/categorias';
  static const proveedores = '/api/proveedores';
  static const productos = '/api/productos';
  static const productoPorCodigo = '/api/productos/codigo'; // + /<codigo>
  static const codigoInterno = '/api/productos/codigo-interno';
  static const fotos = '/api/fotos'; // + /<archivo>
  static const entradas = '/api/inventario/entradas';
  static const mermas = '/api/inventario/mermas';
  static const ajustes = '/api/inventario/ajustes';
  static const importarPrevia = '/api/importacion/previa';
  static const importarConfirmar = '/api/importacion/confirmar';
}

/// Filtros de la lista de productos (RF-02).
enum FiltroProductos {
  todos('todos'),
  stockBajo('stock_bajo'),
  porVencer('por_vencer');

  const FiltroProductos(this.codigo);
  final String codigo;
}

/// Entrada de mercadería (RF-10, RF-12): crea un lote nuevo.
///
/// El `id` lo genera quien envía; si se reenvía la misma solicitud, el servidor
/// no duplica el lote.
class SolicitudEntrada {
  const SolicitudEntrada({
    required this.id,
    required this.productoId,
    required this.cantidad,
    this.fechaVencimiento,
    this.precioCompra,
    this.proveedorId,
  });

  final String id;
  final String productoId;

  /// En milésimas.
  final int cantidad;
  final String? fechaVencimiento;

  /// En céntimos.
  final int? precioCompra;
  final String? proveedorId;

  factory SolicitudEntrada.fromJson(Map<String, dynamic> j) => SolicitudEntrada(
        id: j['id'] as String,
        productoId: j['productoId'] as String,
        cantidad: j['cantidad'] as int,
        fechaVencimiento: j['fechaVencimiento'] as String?,
        precioCompra: j['precioCompra'] as int?,
        proveedorId: j['proveedorId'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'productoId': productoId,
        'cantidad': cantidad,
        'fechaVencimiento': fechaVencimiento,
        'precioCompra': precioCompra,
        'proveedorId': proveedorId,
      };
}

/// Salida que no es venta: merma, vencido, roto, consumo interno (RF-12).
/// Si no se indica `loteId`, se descuenta primero del lote que vence antes.
class SolicitudMerma {
  const SolicitudMerma({
    required this.id,
    required this.productoId,
    required this.cantidad,
    required this.motivo,
    this.loteId,
  });

  final String id;
  final String productoId;

  /// En milésimas, positiva (lo que sale).
  final int cantidad;
  final String motivo;
  final String? loteId;

  factory SolicitudMerma.fromJson(Map<String, dynamic> j) => SolicitudMerma(
        id: j['id'] as String,
        productoId: j['productoId'] as String,
        cantidad: j['cantidad'] as int,
        motivo: j['motivo'] as String,
        loteId: j['loteId'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'productoId': productoId,
        'cantidad': cantidad,
        'motivo': motivo,
        'loteId': loteId,
      };
}

/// Ajuste por conteo (RF-12): se indica cuánto hay realmente y el servidor
/// calcula la diferencia.
class SolicitudAjuste {
  const SolicitudAjuste({
    required this.id,
    required this.productoId,
    required this.cantidadContada,
    required this.motivo,
  });

  final String id;
  final String productoId;

  /// En milésimas.
  final int cantidadContada;
  final String motivo;

  factory SolicitudAjuste.fromJson(Map<String, dynamic> j) => SolicitudAjuste(
        id: j['id'] as String,
        productoId: j['productoId'] as String,
        cantidadContada: j['cantidadContada'] as int,
        motivo: j['motivo'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'productoId': productoId,
        'cantidadContada': cantidadContada,
        'motivo': motivo,
      };
}

/// Una fila del CSV ya interpretada (para la vista previa, RF-30).
class FilaImportacion {
  const FilaImportacion({
    required this.numeroFila,
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.precioVenta,
    required this.stockInicial,
  });

  final int numeroFila;
  final String? codigo;
  final String nombre;
  final String categoria;
  final int precioVenta;
  final int stockInicial;

  factory FilaImportacion.fromJson(Map<String, dynamic> j) => FilaImportacion(
        numeroFila: j['numeroFila'] as int,
        codigo: j['codigo'] as String?,
        nombre: j['nombre'] as String,
        categoria: j['categoria'] as String,
        precioVenta: j['precioVenta'] as int,
        stockInicial: j['stockInicial'] as int,
      );

  Map<String, dynamic> toJson() => {
        'numeroFila': numeroFila,
        'codigo': codigo,
        'nombre': nombre,
        'categoria': categoria,
        'precioVenta': precioVenta,
        'stockInicial': stockInicial,
      };
}

class ErrorImportacion {
  const ErrorImportacion(this.numeroFila, this.mensaje);

  /// Fila del archivo (la 1 es la cabecera). 0 = error de todo el archivo.
  final int numeroFila;
  final String mensaje;

  factory ErrorImportacion.fromJson(Map<String, dynamic> j) =>
      ErrorImportacion(j['numeroFila'] as int, j['mensaje'] as String);

  Map<String, dynamic> toJson() => {'numeroFila': numeroFila, 'mensaje': mensaje};

  @override
  String toString() =>
      numeroFila == 0 ? mensaje : 'Fila $numeroFila: $mensaje';
}

/// Respuesta de la vista previa y de la confirmación de una importación CSV.
class ResultadoImportacion {
  const ResultadoImportacion({
    required this.filasLeidas,
    required this.validas,
    required this.errores,
    this.importadas = 0,
  });

  /// Filas de datos del archivo (sin contar la cabecera).
  final int filasLeidas;

  /// Filas sin errores, listas para importar.
  final List<FilaImportacion> validas;
  final List<ErrorImportacion> errores;

  /// Productos creados (solo en la confirmación).
  final int importadas;

  factory ResultadoImportacion.fromJson(Map<String, dynamic> j) =>
      ResultadoImportacion(
        filasLeidas: j['filasLeidas'] as int,
        validas: [
          for (final f in j['validas'] as List)
            FilaImportacion.fromJson(f as Map<String, dynamic>)
        ],
        errores: [
          for (final e in j['errores'] as List)
            ErrorImportacion.fromJson(e as Map<String, dynamic>)
        ],
        importadas: j['importadas'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'filasLeidas': filasLeidas,
        'validas': [for (final f in validas) f.toJson()],
        'errores': [for (final e in errores) e.toJson()],
        'importadas': importadas,
      };
}
