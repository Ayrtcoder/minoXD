import '../db/base_datos.dart';
import 'repositorio_categorias.dart';
import 'repositorio_configuracion.dart';
import 'repositorio_inventario.dart';
import 'repositorio_productos.dart';
import 'repositorio_proveedores.dart';
import 'repositorio_usuarios.dart';

export 'repositorio_categorias.dart';
export 'repositorio_configuracion.dart';
export 'repositorio_inventario.dart';
export 'repositorio_productos.dart';
export 'repositorio_proveedores.dart';
export 'repositorio_usuarios.dart';

/// Todos los repositorios juntos, sobre una misma base de datos.
class Repositorios {
  Repositorios(this.bd)
      : usuarios = RepositorioUsuarios(bd.db),
        categorias = RepositorioCategorias(bd.db),
        proveedores = RepositorioProveedores(bd.db),
        productos = RepositorioProductos(bd.db),
        inventario = RepositorioInventario(bd.db),
        configuracion = RepositorioConfiguracion(bd.db);

  final BaseDatos bd;
  final RepositorioUsuarios usuarios;
  final RepositorioCategorias categorias;
  final RepositorioProveedores proveedores;
  final RepositorioProductos productos;
  final RepositorioInventario inventario;
  final RepositorioConfiguracion configuracion;
}
