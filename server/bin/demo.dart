import 'dart:io';

import 'package:mino_server/mino_server.dart';

import 'comun.dart';

/// Carga los datos de demostración (RF-31).
///
///   dart run bin/demo.dart              (solo si la base está vacía)
///   dart run bin/demo.dart --reiniciar  (BORRA todo y carga la demo)
void main(List<String> args) {
  final parser = opcionesBase()
    ..addFlag('reiniciar',
        negatable: false,
        help: 'Borra la base de datos y las fotos antes de cargar la demo.');
  final opciones = leerOpciones(parser, args, 'Uso: dart run bin/demo.dart [opciones]');

  final carpeta = opciones.option('datos')!;
  final ruta = rutaBaseDatos(carpeta);

  if (opciones.flag('reiniciar')) {
    for (final sufijo in ['', '-wal', '-shm']) {
      final f = File('$ruta$sufijo');
      if (f.existsSync()) f.deleteSync();
    }
    final fotos = Directory(rutaFotos(carpeta));
    if (fotos.existsSync()) fotos.deleteSync(recursive: true);
    stdout.writeln('Base de datos borrada.');
  }

  final bd = BaseDatos.abrir(ruta);
  try {
    final s = Servicios(bd, carpetaFotos: rutaFotos(carpeta));
    stdout.writeln('Cargando datos de demostración...');
    final r = cargarDatosDemo(s);
    stdout.writeln('''

Listo:
  ${r.productos} productos en ${r.categorias} categorías, con ${r.lotes} lotes
  ${r.proveedores} proveedores
  ${r.conStockBajo} productos con stock bajo
  ${r.porVencer} lotes que vencen esta semana y ${r.vencidos} ya vencidos
''');
    if (r.usuariosCreados.isNotEmpty) {
      stdout.writeln('Usuarios de prueba:');
      for (final (nombre, rol, pin) in r.usuariosCreados) {
        stdout.writeln('  ${nombre.padRight(18)} ${rol.etiqueta.padRight(14)} PIN $pin');
      }
    }
    for (final n in r.usuariosExistentes) {
      stdout.writeln('  "$n" ya existía: se mantiene con su PIN actual.');
    }
    stdout.writeln('\nAhora arranca el servidor: dart run bin/servidor.dart');
  } on StateError catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
  } finally {
    bd.cerrar();
  }
}
