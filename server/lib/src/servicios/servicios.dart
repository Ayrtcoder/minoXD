import '../db/base_datos.dart';
import '../repositorios/repositorios.dart';
import 'servicio_autenticacion.dart';
import 'servicio_importacion.dart';
import 'servicio_productos.dart';
import 'servicio_stock.dart';
import 'servicio_usuarios.dart';

export 'servicio_autenticacion.dart';
export 'servicio_importacion.dart';
export 'servicio_productos.dart';
export 'servicio_stock.dart';
export 'servicio_usuarios.dart';

/// Todos los servicios del servidor, armados sobre una base de datos.
class Servicios {
  factory Servicios(BaseDatos bd, {required String carpetaFotos, int costoBcrypt = 10}) {
    final repos = Repositorios(bd);
    final auth = ServicioAutenticacion(repos, costoBcrypt: costoBcrypt);
    final stock = ServicioStock(repos);
    return Servicios._(
      repos: repos,
      auth: auth,
      usuarios: ServicioUsuarios(repos, auth),
      productos: ServicioProductos(repos, carpetaFotos: carpetaFotos),
      stock: stock,
      importacion: ServicioImportacion(repos, stock),
    );
  }

  Servicios._({
    required this.repos,
    required this.auth,
    required this.usuarios,
    required this.productos,
    required this.stock,
    required this.importacion,
  });

  final Repositorios repos;
  final ServicioAutenticacion auth;
  final ServicioUsuarios usuarios;
  final ServicioProductos productos;
  final ServicioStock stock;
  final ServicioImportacion importacion;
}
