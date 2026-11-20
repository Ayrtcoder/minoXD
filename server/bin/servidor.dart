import 'dart:async';
import 'dart:io';

import 'package:mino_server/mino_server.dart';
import 'package:mino_shared/mino_shared.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf_io.dart' as shelf_io;

import 'comun.dart';

/// Arranca el servidor de Mino en la red local.
///
///   dart run bin/servidor.dart [--puerto 8080] [--datos datos]
Future<void> main(List<String> args) async {
  final parser = opcionesBase()
    ..addOption('puerto', defaultsTo: '$puertoPorDefecto', help: 'Puerto HTTP.')
    ..addFlag('mdns', defaultsTo: true, help: 'Anunciar el servidor en la red (mDNS).')
    ..addFlag('silencioso', negatable: false, help: 'No mostrar cada petición.');
  final opciones = leerOpciones(parser, args, 'Uso: dart run bin/servidor.dart [opciones]');

  final puerto = int.tryParse(opciones.option('puerto')!);
  if (puerto == null) {
    stderr.writeln('El puerto debe ser un número');
    exit(64);
  }
  final carpeta = p.absolute(opciones.option('datos')!);
  final bd = BaseDatos.abrir(rutaBaseDatos(carpeta));
  final servicios = Servicios(bd, carpetaFotos: rutaFotos(carpeta));

  // Primera vez sin usuarios: se crea un administrador para poder entrar.
  if (servicios.repos.usuarios.contar() == 0) {
    servicios.usuarios.crear(nombre: 'Administrador', rol: Rol.admin, pin: '1234');
    stdout.writeln('>> No había usuarios: se creó "Administrador" con PIN 1234.\n'
        '   Cámbialo desde la app (Usuarios) o carga la demo con: dart run bin/demo.dart\n');
  }

  final HttpServer http;
  try {
    http = await shelf_io.serve(
      crearManejador(servicios, registrarPeticiones: !opciones.flag('silencioso')),
      InternetAddress.anyIPv4,
      puerto,
    );
  } on SocketException catch (e) {
    stderr.writeln('No se pudo usar el puerto $puerto (${e.osError?.message ?? e.message}).\n'
        '¿Ya hay otro servidor Mino abierto? Ciérralo o usa --puerto 8081');
    exit(1);
  }
  http.autoCompress = true;

  AnunciadorMdns? mdns;
  if (opciones.flag('mdns')) {
    mdns = AnunciadorMdns(puerto: puerto);
    try {
      await mdns.iniciar();
    } catch (e) {
      mdns = null;
      stderr.writeln('Aviso: no se pudo anunciar por mDNS ($e).\n'
          'Los celulares tendrán que escribir la IP a mano.');
    }
  }

  final ips = await direccionesLocales();
  final tienda = servicios.repos.configuracion.leer(ClavesConfig.nombreTienda);
  stdout.writeln('''
==========================================================
  Servidor Mino funcionando — $tienda
  Datos en: $carpeta

  Desde esta PC:     http://localhost:$puerto${Rutas.salud}
  Desde el celular:  ${ips.isEmpty ? '(no hay red: conecta la PC al WiFi)' : ips.map((ip) => 'http://${ip.address}:$puerto').join('\n                     ')}
  mDNS:              ${mdns != null ? 'activo ($tipoServicioMdns)' : 'desactivado'}

  Para detenerlo: Ctrl + C
==========================================================
''');

  var cerrando = false;
  Future<void> cerrar(ProcessSignal senal) async {
    if (cerrando) return;
    cerrando = true;
    stdout.writeln('\nCerrando el servidor...');
    mdns?.detener();
    await http.close(force: true);
    bd.cerrar();
    exit(0);
  }

  ProcessSignal.sigint.watch().listen(cerrar);
  if (!Platform.isWindows) ProcessSignal.sigterm.watch().listen(cerrar);
}
