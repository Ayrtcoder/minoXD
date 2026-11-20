import 'package:material_ui/material_ui.dart';

/// Tema claro y oscuro, con botones grandes y buen contraste (REQUISITOS.md).
ThemeData crearTema(Brightness brillo) {
  final colores = ColorScheme.fromSeed(
    seedColor: const Color(0xFF00796B), // verde azulado
    brightness: brillo,
    contrastLevel: 0.5,
  );
  const alto = Size.fromHeight(56);
  const texto = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
  return ThemeData(
    colorScheme: colores,
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: alto, textStyle: texto),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: alto, textStyle: texto),
    ),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    listTileTheme: const ListTileThemeData(minVerticalPadding: 10),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// Colores de estado del stock, legibles en claro y oscuro.
extension ColoresMino on ColorScheme {
  Color get alerta => error;
  Color get aviso => brightness == Brightness.light ? const Color(0xFF8A5100) : const Color(0xFFFFB960);
  Color get correcto => brightness == Brightness.light ? const Color(0xFF1B6B2F) : const Color(0xFF8BD89A);
}
