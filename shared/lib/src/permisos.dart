/// Tabla de permisos por rol (REQUISITOS.md, "Usuarios y roles").
///
/// Es la **fuente única**: el servidor la usa para validar cada petición y la
/// app para decidir qué botones mostrar.
library;

import 'enums.dart';

enum Permiso {
  verProductos,
  crearProducto,
  editarProducto,

  /// Cambiar el precio de venta y de compra de un producto.
  cambiarPrecios,

  /// Ver el precio de compra y la ganancia.
  verCostos,
  registrarVentas,
  anularVenta,
  registrarEntrada,
  registrarMermaYAjuste,
  verAlertasStock,
  verAlertasVencimiento,
  gestionarCaja,
  verReportes,
  gestionarUsuarios,
  gestionarProveedores,
  gestionarCategorias,
  importarCsv,
  configuracion,
}

const Map<Rol, Set<Permiso>> _permisosPorRol = {
  Rol.admin: {...Permiso.values},
  Rol.cajero: {
    Permiso.verProductos,
    Permiso.registrarVentas,
    Permiso.verAlertasStock,
    Permiso.gestionarCaja,
  },
  Rol.reponedor: {
    Permiso.verProductos,
    // Crea y edita solo datos básicos: el servidor ignora los precios que envíe.
    Permiso.crearProducto,
    Permiso.editarProducto,
    Permiso.registrarEntrada,
    Permiso.registrarMermaYAjuste,
    Permiso.verAlertasStock,
    Permiso.verAlertasVencimiento,
  },
};

extension PermisosDeRol on Rol {
  Set<Permiso> get permisos => _permisosPorRol[this]!;
  bool puede(Permiso permiso) => permisos.contains(permiso);
}
