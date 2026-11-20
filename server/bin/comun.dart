import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

/// Opciones comunes a los comandos del servidor.
ArgParser opcionesBase() => ArgParser()
  ..addOption('datos',
      defaultsTo: 'datos',
      help: 'Carpeta donde se guardan la base de datos y las fotos.')
  ..addFlag('ayuda', abbr: 'h', negatable: false, help: 'Muestra esta ayuda.');

ArgResults leerOpciones(ArgParser parser, List<String> args, String uso) {
  try {
    final r = parser.parse(args);
    if (r.flag('ayuda')) {
      stdout.writeln('$uso\n\n${parser.usage}');
      exit(0);
    }
    return r;
  } on FormatException catch (e) {
    stderr.writeln('${e.message}\n\n$uso\n\n${parser.usage}');
    exit(64);
  }
}

String rutaBaseDatos(String carpetaDatos) => p.join(carpetaDatos, 'mino.db');
String rutaFotos(String carpetaDatos) => p.join(carpetaDatos, 'fotos');
