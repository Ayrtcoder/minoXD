import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mino_shared/mino_shared.dart';

import 'cliente_api.dart';
import 'config_local.dart';

/// Se reemplaza en `main()` con la configuración ya cargada.
final configLocalProvider = Provider<ConfigLocal>(
  (ref) => throw UnimplementedError('configLocalProvider se define en main()'),
);

class EstadoSesion {
  const EstadoSesion({this.urlServidor, this.token, this.usuario, this.aviso});

  final String? urlServidor;
  final String? token;
  final Usuario? usuario;

  /// Mensaje para la pantalla de ingreso (ej.: "La sesión expiró").
  final String? aviso;

  bool get conServidor => urlServidor != null;
  bool get conSesion => token != null && usuario != null;
  bool puede(Permiso p) => usuario?.rol.puede(p) ?? false;
}

class SesionNotifier extends Notifier<EstadoSesion> {
  ConfigLocal get _config => ref.read(configLocalProvider);

  @override
  EstadoSesion build() {
    final c = ref.read(configLocalProvider);
    return EstadoSesion(urlServidor: c.urlServidor, token: c.token, usuario: c.usuario);
  }

  Future<void> elegirServidor(String url) async {
    await _config.guardarServidor(url);
    await _config.borrarSesion();
    state = EstadoSesion(urlServidor: url);
  }

  Future<void> olvidarServidor() async {
    await _config.guardarServidor(null);
    await _config.borrarSesion();
    state = const EstadoSesion();
  }

  Future<void> iniciarSesion(String usuarioId, String pin) async {
    // Cliente propio (sin token): apiProvider depende de esta sesión, así que
    // usarlo aquí sería una dependencia circular.
    final r = await ClienteApi(urlBase: state.urlServidor!).iniciarSesion(usuarioId, pin);
    await _config.guardarSesion(r.token, r.usuario);
    state = EstadoSesion(urlServidor: state.urlServidor, token: r.token, usuario: r.usuario);
  }

  Future<void> cerrarSesion({String? aviso}) async {
    await _config.borrarSesion();
    state = EstadoSesion(urlServidor: state.urlServidor, aviso: aviso);
  }
}

final sesionProvider = NotifierProvider<SesionNotifier, EstadoSesion>(SesionNotifier.new);

/// Cliente de la API con el servidor y el token actuales.
final apiProvider = Provider<ClienteApi>((ref) {
  final s = ref.watch(sesionProvider);
  return ClienteApi(
    urlBase: s.urlServidor ?? 'http://localhost',
    token: s.token,
    alExpirarSesion: (mensaje) {
      if (ref.read(sesionProvider).conSesion) {
        ref.read(sesionProvider.notifier).cerrarSesion(aviso: mensaje);
      }
    },
  );
});

/// Usuario con sesión (solo usar en pantallas que requieren sesión).
final usuarioActualProvider = Provider<Usuario>((ref) => ref.watch(sesionProvider).usuario!);

final categoriasProvider = FutureProvider.autoDispose<List<Categoria>>(
  (ref) => ref.watch(apiProvider).categorias(),
);

final proveedoresProvider = FutureProvider.autoDispose<List<Proveedor>>(
  (ref) => ref.watch(apiProvider).proveedores(),
);
