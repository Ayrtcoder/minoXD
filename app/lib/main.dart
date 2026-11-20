import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'funciones/conexion/pantalla_conexion.dart';
import 'funciones/inicio/pantalla_inicio.dart';
import 'funciones/sesion/pantalla_ingreso.dart';
import 'nucleo/config_local.dart';
import 'nucleo/proveedores.dart';
import 'nucleo/tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(ProviderScope(
    overrides: [configLocalProvider.overrideWithValue(ConfigLocal(prefs))],
    // Sin reintentos automáticos: los errores se muestran con un botón "Reintentar".
    retry: (_, _) => null,
    child: const MinoApp(),
  ));
}

final _navegador = GlobalKey<NavigatorState>();

class MinoApp extends ConsumerWidget {
  const MinoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider);

    // Al cerrar sesión (o si vence), se cierran todas las pantallas abiertas.
    ref.listen(sesionProvider, (antes, ahora) {
      if ((antes?.conSesion ?? false) && !ahora.conSesion) {
        _navegador.currentState?.popUntil((r) => r.isFirst);
      }
    });

    return MaterialApp(
      title: 'Mino',
      navigatorKey: _navegador,
      debugShowCheckedModeBanner: false,
      theme: crearTema(Brightness.light),
      darkTheme: crearTema(Brightness.dark),
      locale: const Locale('es', 'PE'),
      home: !sesion.conServidor
          ? const PantallaConexion()
          : !sesion.conSesion
              ? const PantallaIngreso()
              : const PantallaInicio(),
    );
  }
}
