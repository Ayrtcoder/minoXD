import 'dart:io';

import 'package:mino_shared/mino_shared.dart';
import 'package:path/path.dart' as p;

import '../error_api.dart';
import '../lectura_json.dart';
import '../repositorios/repositorios.dart';

/// Reglas de productos (RF-01 a RF-06).
class ServicioProductos {
  ServicioProductos(this._repos, {required this.carpetaFotos});

  final Repositorios _repos;
  final String carpetaFotos;

  static const tamanoMaximoFoto = 5 * 1024 * 1024;

  /// Quita el precio de compra a quien no puede ver costos (RF-04).
  static Producto vistaPara(Producto prod, Usuario u) =>
      u.rol.puede(Permiso.verCostos) ? prod : _sinCosto(prod);

  static Lote loteVistaPara(Lote l, Usuario u) => u.rol.puede(Permiso.verCostos)
      ? l
      : Lote(
          id: l.id,
          productoId: l.productoId,
          cantidadInicial: l.cantidadInicial,
          cantidadActual: l.cantidadActual,
          fechaVencimiento: l.fechaVencimiento,
          proveedorId: l.proveedorId,
          fechaIngreso: l.fechaIngreso,
          actualizadoEn: l.actualizadoEn,
        );

  static Producto _sinCosto(Producto x) =>
      Producto.fromJson(x.toJson()..['precioCompra'] = null);

  Producto obtener(String id) =>
      _repos.productos.buscar(id) ??
      (throw const ErrorApi.noEncontrado('Producto no encontrado'));

  /// Crea un producto. El reponedor solo llena datos básicos: los precios que
  /// envíe se ignoran y quedan en 0 hasta que el administrador los ponga.
  Producto crear(Map<String, dynamic> datos, Usuario usuario) {
    final id = datos.texto('id') ?? nuevoId();
    if (!esUuid(id)) throw const ErrorApi.datosInvalidos('Id no válido');
    if (_repos.productos.buscar(id) != null) {
      throw const ErrorApi.conflicto('Ya existe un producto con ese id');
    }
    final puedePrecios = usuario.rol.puede(Permiso.cambiarPrecios);

    final prod = Producto(
      id: id,
      codigoBarras: _codigo(datos.texto('codigoBarras'), exceptoId: id),
      nombre: _nombre(datos.texto('nombre')),
      categoriaId: _categoria(datos.texto('categoriaId')),
      unidad: _unidad(datos.texto('unidad')) ?? Unidad.unidad,
      precioCompra: puedePrecios ? _precio(datos, 'precioCompra') ?? 0 : 0,
      precioVenta: puedePrecios ? _precio(datos, 'precioVenta') ?? 0 : 0,
      stockMinimo: _stockMinimo(datos) ?? 0,
      proveedorId: _proveedor(datos.texto('proveedorId')),
      actualizadoEn: ahoraIso(),
    );
    _repos.productos.crear(prod);
    return obtener(id);
  }

  /// Actualiza solo los campos que vienen en [datos].
  Producto actualizar(String id, Map<String, dynamic> datos, Usuario usuario) {
    final a = obtener(id);
    final puedePrecios = usuario.rol.puede(Permiso.cambiarPrecios);
    final esAdmin = usuario.rol == Rol.admin;

    final prod = Producto(
      id: id,
      codigoBarras: datos.tiene('codigoBarras')
          ? _codigo(datos.texto('codigoBarras'), exceptoId: id)
          : a.codigoBarras,
      nombre: datos.tiene('nombre') ? _nombre(datos.texto('nombre')) : a.nombre,
      categoriaId: datos.tiene('categoriaId')
          ? _categoria(datos.texto('categoriaId'))
          : a.categoriaId,
      unidad: _unidad(datos.texto('unidad')) ?? a.unidad,
      precioCompra: (puedePrecios ? _precio(datos, 'precioCompra') : null) ?? a.precioCompra,
      precioVenta: (puedePrecios ? _precio(datos, 'precioVenta') : null) ?? a.precioVenta,
      stockMinimo: _stockMinimo(datos) ?? a.stockMinimo,
      proveedorId: datos.tiene('proveedorId')
          ? _proveedor(datos.texto('proveedorId'))
          : a.proveedorId,
      foto: a.foto,
      // Desactivar (RF-05) es decisión del administrador.
      activo: esAdmin ? datos.booleano('activo') ?? a.activo : a.activo,
      actualizadoEn: ahoraIso(),
    );
    _repos.productos.actualizar(prod);
    return obtener(id);
  }

  /// Código interno para productos sin código de barras (RF-06).
  String generarCodigoInterno() {
    return _repos.bd.transaccion(() {
      while (true) {
        final n = _repos.configuracion.tomarSiguiente(ClavesConfig.siguienteCodigoInterno);
        final codigo = codigoInterno(n);
        if (!_repos.productos.existeCodigo(codigo)) return codigo;
      }
    });
  }

  /// Guarda la foto (JPEG o PNG) en la carpeta de fotos y reemplaza la anterior.
  Producto guardarFoto(String id, List<int> bytes) {
    final prod = obtener(id);
    if (bytes.isEmpty) throw const ErrorApi.datosInvalidos('La foto está vacía');
    if (bytes.length > tamanoMaximoFoto) {
      throw const ErrorApi.datosInvalidos('La foto pesa más de 5 MB');
    }
    final esJpeg = bytes.length > 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF;
    final esPng = bytes.length > 4 && bytes[0] == 0x89 && bytes[1] == 0x50 &&
        bytes[2] == 0x4E && bytes[3] == 0x47;
    if (!esJpeg && !esPng) {
      throw const ErrorApi.datosInvalidos('La foto debe ser JPG o PNG');
    }

    Directory(carpetaFotos).createSync(recursive: true);
    final archivo = '$id-${DateTime.now().millisecondsSinceEpoch}.${esJpeg ? 'jpg' : 'png'}';
    File(p.join(carpetaFotos, archivo)).writeAsBytesSync(bytes, flush: true);

    final anterior = prod.foto;
    _repos.productos.actualizar(Producto.fromJson(prod.toJson()
      ..['foto'] = archivo
      ..['actualizadoEn'] = ahoraIso()));
    if (anterior != null) {
      final viejo = File(p.join(carpetaFotos, anterior));
      if (viejo.existsSync()) viejo.deleteSync();
    }
    return obtener(id);
  }

  /// Ruta de una foto, comprobando que el nombre no intente salir de la carpeta.
  File? archivoFoto(String nombre) {
    if (!RegExp(r'^[0-9a-fA-F-]+-\d+\.(jpg|png)$').hasMatch(nombre)) return null;
    final f = File(p.join(carpetaFotos, nombre));
    return f.existsSync() ? f : null;
  }

  // ------------------------------------------------------------ Validaciones

  String _nombre(String? nombre) {
    final n = (nombre ?? '').trim().replaceAll(RegExp(r'\s+'), ' ');
    if (n.length < 2) throw const ErrorApi.datosInvalidos('Escribe el nombre del producto');
    if (n.length > 120) throw const ErrorApi.datosInvalidos('El nombre es muy largo');
    return n;
  }

  String? _codigo(String? codigo, {required String exceptoId}) {
    final c = (codigo ?? '').trim();
    if (c.isEmpty) return null;
    if (!RegExp(r'^[0-9A-Za-z\-]{3,32}$').hasMatch(c)) {
      throw const ErrorApi.datosInvalidos(
          'El código de barras solo puede tener números y letras (3 a 32)');
    }
    if (_repos.productos.existeCodigo(c, exceptoId: exceptoId)) {
      final otro = _repos.productos.buscarPorCodigo(c)!;
      throw ErrorApi.conflicto('El código $c ya es de "${otro.nombre}"');
    }
    return c;
  }

  String? _categoria(String? id) {
    if (id == null || id.isEmpty) return null;
    if (_repos.categorias.buscar(id) == null) {
      throw const ErrorApi.datosInvalidos('Categoría no encontrada');
    }
    return id;
  }

  String? _proveedor(String? id) {
    if (id == null || id.isEmpty) return null;
    if (_repos.proveedores.buscar(id) == null) {
      throw const ErrorApi.datosInvalidos('Proveedor no encontrado');
    }
    return id;
  }

  Unidad? _unidad(String? codigo) {
    if (codigo == null) return null;
    try {
      return Unidad.desdeCodigo(codigo);
    } on FormatException {
      throw ErrorApi.datosInvalidos('Unidad no válida: $codigo');
    }
  }

  int? _precio(Map<String, dynamic> datos, String clave) {
    final v = datos.entero(clave);
    if (v != null && (v < 0 || v > 100000000)) {
      throw const ErrorApi.datosInvalidos('Precio fuera de rango');
    }
    return v;
  }

  int? _stockMinimo(Map<String, dynamic> datos) {
    final v = datos.entero('stockMinimo');
    if (v != null && v < 0) {
      throw const ErrorApi.datosInvalidos('El stock mínimo no puede ser negativo');
    }
    return v;
  }
}
