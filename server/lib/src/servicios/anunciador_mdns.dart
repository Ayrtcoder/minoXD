import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mino_shared/mino_shared.dart';

/// Anuncia el servidor en la red local por mDNS / DNS-SD, para que los
/// celulares lo encuentren solos (la app lo busca con bonsoir).
///
/// Es un respondedor mínimo: contesta las preguntas por el servicio
/// `_mino._tcp.local`, su instancia y su nombre de equipo. Si algo falla
/// (por ejemplo, el firewall), los celulares igual pueden escribir la IP a mano.
class AnunciadorMdns {
  AnunciadorMdns({required this.puerto, this.alRegistrar});

  final int puerto;
  final void Function(String mensaje)? alRegistrar;

  static final _grupo = InternetAddress('224.0.0.251');
  static const _puertoMdns = 5353;

  RawDatagramSocket? _socket;
  List<InternetAddress> _direcciones = [];

  Future<void> iniciar() async {
    _direcciones = await direccionesLocales();
    final socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      _puertoMdns,
      reuseAddress: true,
    );
    socket.multicastHops = 255;
    socket.multicastLoopback = true;

    // Unirse al grupo mDNS en cada tarjeta de red (WiFi, cable...).
    var unido = false;
    for (final interfaz in await NetworkInterface.list(type: InternetAddressType.IPv4)) {
      try {
        socket.joinMulticast(_grupo, interfaz);
        unido = true;
      } on SocketException {
        // Algunas interfaces virtuales no admiten multicast.
      }
    }
    if (!unido) socket.joinMulticast(_grupo);

    socket.listen((evento) {
      if (evento != RawSocketEvent.read) return;
      final datagrama = socket.receive();
      if (datagrama == null) return;
      try {
        _atender(datagrama);
      } catch (_) {
        // Paquete mal formado: se ignora.
      }
    });
    _socket = socket;

    // Anuncio inicial (dos veces, como recomienda el estándar).
    _anunciar();
    Timer(const Duration(seconds: 1), _anunciar);
  }

  void detener() {
    // "Despedida": TTL 0 para que los celulares lo olviden.
    _enviarMulticast(construirAnuncio(_direcciones, puerto, ttl: 0));
    _socket?.close();
    _socket = null;
  }

  void _anunciar() => _enviarMulticast(construirAnuncio(_direcciones, puerto));

  void _enviarMulticast(Uint8List paquete) => _socket?.send(paquete, _grupo, _puertoMdns);

  void _atender(Datagram d) {
    final respuesta = construirRespuesta(
      d.data,
      origen: d.address,
      puertoOrigen: d.port,
      direcciones: _direcciones,
      puerto: puerto,
    );
    if (respuesta == null) return;
    if (d.port != _puertoMdns) {
      // Consulta "unicast heredada": se contesta solo a quien preguntó.
      _socket?.send(respuesta, d.address, d.port);
    } else {
      _enviarMulticast(respuesta);
      _socket?.send(respuesta, d.address, _puertoMdns);
    }
    alRegistrar?.call('mDNS: respondí a ${d.address.address}');
  }
}

/// IPv4 de esta PC en la red local (sin la de loopback 127.0.0.1).
Future<List<InternetAddress>> direccionesLocales() async => [
      for (final i in await NetworkInterface.list(type: InternetAddressType.IPv4))
        for (final a in i.addresses)
          if (!a.isLoopback && !a.isLinkLocal) a,
    ];

// ------------------------------------------------------------------- DNS

const nombreEquipoMdns = 'mino-servidor';

final _servicio = [...tipoServicioMdns.split('.'), 'local'];
final _instancia = [nombreServicioMdns, ..._servicio];
final _equipo = [nombreEquipoMdns, 'local'];
const _metaConsulta = ['_services', '_dns-sd', '_udp', 'local'];

const _tipoA = 1, _tipoPtr = 12, _tipoTxt = 16, _tipoSrv = 33, _tipoAny = 255;

String _clave(List<String> etiquetas) => etiquetas.join('.').toLowerCase();

/// Paquete de anuncio con todos los registros (PTR, SRV, TXT y A).
Uint8List construirAnuncio(List<InternetAddress> direcciones, int puerto, {int ttl = 120}) {
  final p = _Paquete();
  p.registros
    ..add(_ptr(_servicio, _instancia, ttl))
    ..add(_srv(puerto, ttl))
    ..add(_txt(ttl))
    ..addAll(direcciones.map((a) => _a(a, ttl)));
  return p.codificar();
}

/// Respuesta a una consulta mDNS, o `null` si la consulta no es para nosotros.
///
/// Si la PC tiene varias IP (WiFi, cable, máquinas virtuales), responde con la
/// que está en la misma red que quien pregunta.
Uint8List? construirRespuesta(
  List<int> datos, {
  required InternetAddress origen,
  required int puertoOrigen,
  required List<InternetAddress> direcciones,
  required int puerto,
}) {
  final bytes = ByteData.sublistView(Uint8List.fromList(datos));
  if (bytes.lengthInBytes < 12) return null;
  final flags = bytes.getUint16(2);
  if (flags & 0x8000 != 0) return null; // es una respuesta, no una pregunta
  final preguntas = bytes.getUint16(4);

  final enMiRed = direcciones.where((a) => _mismaRed(a, origen)).toList();
  final misIps = enMiRed.isEmpty ? direcciones : enMiRed;

  final respuesta = _Paquete();
  final adicionales = <_Registro>[];
  final copiaPreguntas = <(List<String>, int, int)>[];
  var pos = 12;

  for (var i = 0; i < preguntas; i++) {
    final (nombre, siguiente) = _leerNombre(bytes, pos);
    final tipo = bytes.getUint16(siguiente);
    final clase = bytes.getUint16(siguiente + 2) & 0x7FFF;
    pos = siguiente + 4;
    copiaPreguntas.add((nombre, tipo, clase));

    final clave = _clave(nombre);
    bool pide(int t) => tipo == t || tipo == _tipoAny;

    if (clave == _clave(_servicio) && pide(_tipoPtr)) {
      respuesta.registros.add(_ptr(_servicio, _instancia, 4500));
      adicionales
        ..add(_srv(puerto, 120))
        ..add(_txt(120))
        ..addAll(misIps.map((a) => _a(a, 120)));
    } else if (clave == _clave(_metaConsulta) && pide(_tipoPtr)) {
      respuesta.registros.add(_ptr(_metaConsulta, _servicio, 4500));
    } else if (clave == _clave(_instancia)) {
      if (pide(_tipoSrv)) respuesta.registros.add(_srv(puerto, 120));
      if (pide(_tipoTxt)) respuesta.registros.add(_txt(120));
      adicionales.addAll(misIps.map((a) => _a(a, 120)));
    } else if (clave == _clave(_equipo) && pide(_tipoA)) {
      respuesta.registros.addAll(misIps.map((a) => _a(a, 120)));
    }
  }

  if (respuesta.registros.isEmpty) return null;
  respuesta.adicionales.addAll(adicionales);

  // Consulta heredada (no viene del puerto 5353): se repite el id y la pregunta.
  if (puertoOrigen != 5353) {
    respuesta.id = bytes.getUint16(0);
    respuesta.preguntas.addAll(copiaPreguntas);
  }
  return respuesta.codificar();
}

bool _mismaRed(InternetAddress a, InternetAddress b) {
  if (a.type != InternetAddressType.IPv4 || b.type != InternetAddressType.IPv4) return false;
  // Redes domésticas típicas: /24 (192.168.1.x).
  return a.rawAddress[0] == b.rawAddress[0] &&
      a.rawAddress[1] == b.rawAddress[1] &&
      a.rawAddress[2] == b.rawAddress[2];
}

(List<String>, int) _leerNombre(ByteData b, int inicio) {
  final etiquetas = <String>[];
  var pos = inicio;
  int? finReal;
  var saltos = 0;
  while (true) {
    final largo = b.getUint8(pos);
    if (largo == 0) {
      pos++;
      break;
    }
    if (largo & 0xC0 == 0xC0) {
      // Puntero de compresión.
      if (++saltos > 20) throw const FormatException('Nombre DNS en bucle');
      finReal ??= pos + 2;
      pos = ((largo & 0x3F) << 8) | b.getUint8(pos + 1);
      continue;
    }
    etiquetas.add(utf8.decode(Uint8List.sublistView(b, pos + 1, pos + 1 + largo),
        allowMalformed: true));
    pos += 1 + largo;
  }
  return (etiquetas, finReal ?? pos);
}

class _Registro {
  _Registro(this.nombre, this.tipo, this.ttl, this.datos, {this.unico = true});
  final List<String> nombre;
  final int tipo;
  final int ttl;
  final List<int> datos;

  /// Registros únicos llevan el bit "cache flush" en la clase.
  final bool unico;
}

_Registro _ptr(List<String> de, List<String> a, int ttl) =>
    _Registro(de, _tipoPtr, ttl, _codificarNombre(a), unico: false);

_Registro _srv(int puerto, int ttl) => _Registro(_instancia, _tipoSrv, ttl, [
      0, 0, // prioridad
      0, 0, // peso
      puerto >> 8, puerto & 0xFF,
      ..._codificarNombre(_equipo),
    ]);

_Registro _txt(int ttl) {
  final datos = <int>[];
  for (final t in ['app=$identificadorApp', 'version=1']) {
    final b = utf8.encode(t);
    datos
      ..add(b.length)
      ..addAll(b);
  }
  return _Registro(_instancia, _tipoTxt, ttl, datos);
}

_Registro _a(InternetAddress ip, int ttl) => _Registro(_equipo, _tipoA, ttl, ip.rawAddress);

List<int> _codificarNombre(List<String> etiquetas) {
  final r = <int>[];
  for (final e in etiquetas) {
    final b = utf8.encode(e);
    r
      ..add(b.length)
      ..addAll(b);
  }
  return r..add(0);
}

class _Paquete {
  int id = 0;
  final preguntas = <(List<String>, int, int)>[];
  final registros = <_Registro>[];
  final adicionales = <_Registro>[];

  Uint8List codificar() {
    final b = BytesBuilder();
    void u16(int v) => b.add([v >> 8 & 0xFF, v & 0xFF]);
    void u32(int v) => b.add([v >> 24 & 0xFF, v >> 16 & 0xFF, v >> 8 & 0xFF, v & 0xFF]);

    u16(id);
    u16(0x8400); // respuesta + autoritativa
    u16(preguntas.length);
    u16(registros.length);
    u16(0);
    u16(adicionales.length);
    for (final (nombre, tipo, clase) in preguntas) {
      b.add(_codificarNombre(nombre));
      u16(tipo);
      u16(clase);
    }
    for (final r in [...registros, ...adicionales]) {
      b.add(_codificarNombre(r.nombre));
      u16(r.tipo);
      u16(r.unico ? 0x8001 : 0x0001);
      u32(r.ttl);
      u16(r.datos.length);
      b.add(r.datos);
    }
    return b.toBytes();
  }
}
