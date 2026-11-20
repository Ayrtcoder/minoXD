import 'dart:async';

import 'package:bonsoir/bonsoir.dart';
import 'package:mino_shared/mino_shared.dart';

class ServidorEncontrado {
  const ServidorEncontrado(this.nombre, this.url);
  final String nombre;
  final String url;
}

/// Busca servidores Mino en la red WiFi por mDNS durante [espera].
Future<List<ServidorEncontrado>> buscarServidores({
  Duration espera = const Duration(seconds: 5),
}) async {
  final discovery = BonsoirDiscovery(type: tipoServicioMdns);
  await discovery.initialize();
  final encontrados = <String, ServidorEncontrado>{};

  final sub = discovery.eventStream!.listen((evento) {
    switch (evento) {
      case BonsoirDiscoveryServiceFoundEvent():
        evento.service.resolve(discovery.serviceResolver);
      case BonsoirDiscoveryServiceResolvedEvent():
        final s = evento.service;
        final ipv4 = s.hostAddresses.where((a) => RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(a));
        final host = ipv4.isNotEmpty ? ipv4.first : s.hostname?.replaceFirst(RegExp(r'\.$'), '');
        if (host != null) {
          final url = 'http://$host:${s.port}';
          encontrados[url] = ServidorEncontrado(s.name, url);
        }
      default:
        break;
    }
  });

  try {
    await discovery.start();
    await Future<void>.delayed(espera);
  } finally {
    await sub.cancel();
    await discovery.stop();
  }
  return encontrados.values.toList();
}

/// Convierte lo que escribe la persona en una URL: "192.168.1.45" →
/// "http://192.168.1.45:8080". Devuelve `null` si no tiene sentido.
String? normalizarDireccion(String texto) {
  var t = texto.trim().replaceAll(' ', '');
  if (t.isEmpty) return null;
  t = t.replaceFirst(RegExp(r'^https?://'), '').replaceFirst(RegExp(r'/+$'), '');
  final m = RegExp(r'^([a-zA-Z0-9.\-]+)(?::(\d{1,5}))?$').firstMatch(t);
  if (m == null) return null;
  return 'http://${m.group(1)}:${m.group(2) ?? puertoPorDefecto}';
}
