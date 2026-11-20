import 'dart:io';

import 'package:mino_server/mino_server.dart';
import 'package:mino_shared/mino_shared.dart';

import 'comun.dart';

/// Importa productos desde un CSV directamente en la PC del servidor (RF-30).
/// También se puede hacer desde la app, como administrador.
///
///   dart run bin/importar.dart ejemplos/productos_ejemplo.csv            (vista previa)
///   dart run bin/importar.dart ejemplos/productos_ejemplo.csv --confirmar
void main(List<String> args) {
  final parser = opcionesBase()
    ..addFlag('confirmar', negatable: false, help: 'Importa las filas válidas.');
  const uso = 'Uso: dart run bin/importar.dart <archivo.csv> [--confirmar]';
  final opciones = leerOpciones(parser, args, uso);
  if (opciones.rest.length != 1) {
    stderr.writeln('$uso\n\n${parser.usage}');
    exit(64);
  }
  final archivo = File(opciones.rest.single);
  if (!archivo.existsSync()) {
    stderr.writeln('No existe el archivo ${archivo.path}');
    exit(66);
  }

  final carpeta = opciones.option('datos')!;
  final bd = BaseDatos.abrir(rutaBaseDatos(carpeta));
  try {
    final s = Servicios(bd, carpetaFotos: rutaFotos(carpeta));
    final bytes = archivo.readAsBytesSync();

    final previa = s.importacion.analizar(bytes);
    stdout.writeln('Filas leídas: ${previa.filasLeidas}');
    stdout.writeln('Válidas:      ${previa.validas.length}');
    stdout.writeln('Con errores:  ${previa.errores.length}');
    for (final e in previa.errores) {
      stdout.writeln('  - $e');
    }
    for (final f in previa.validas.take(10)) {
      stdout.writeln('  + ${f.nombre} (${f.categoria}) ${formatearSoles(f.precioVenta)} '
          'stock ${formatearCantidad(f.stockInicial)}');
    }
    if (previa.validas.length > 10) stdout.writeln('  ... y ${previa.validas.length - 10} más');

    if (!opciones.flag('confirmar')) {
      stdout.writeln('\nEsto fue solo una vista previa. Para importar agrega --confirmar');
      return;
    }
    final admins = s.repos.usuarios.listar(soloActivos: true).where((u) => u.rol == Rol.admin);
    if (admins.isEmpty) {
      stderr.writeln('No hay un administrador activo. Arranca el servidor una vez primero.');
      exitCode = 1;
      return;
    }
    final r = s.importacion.importar(bytes, admins.first);
    stdout.writeln('\nSe importaron ${r.importadas} productos.');
  } on ErrorApi catch (e) {
    stderr.writeln(e.mensaje);
    exitCode = 1;
  } finally {
    bd.cerrar();
  }
}
