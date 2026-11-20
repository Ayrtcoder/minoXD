import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_app/main.dart';
import 'package:mino_app/nucleo/config_local.dart';
import 'package:mino_app/nucleo/proveedores.dart';
import 'package:mino_shared/mino_shared.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Widget> app(Map<String, Object> valores) async {
  SharedPreferences.setMockInitialValues(valores);
  final prefs = await SharedPreferences.getInstance();
  return ProviderScope(
    overrides: [configLocalProvider.overrideWithValue(ConfigLocal(prefs))],
    retry: (_, _) => null,
    child: const MinoApp(),
  );
}

void main() {
  testWidgets('sin servidor guardado, pide conectarse', (tester) async {
    await tester.pumpWidget(await app({}));
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Conectar con el servidor'), findsOneWidget);
    expect(find.text('O escribe la IP de la PC'), findsOneWidget);
  });

  testWidgets('una IP mal escrita muestra un aviso', (tester) async {
    await tester.pumpWidget(await app({}));
    await tester.pump(const Duration(seconds: 6));
    await tester.enterText(find.byType(TextField), '192.168.1.45:abc');
    await tester.ensureVisible(find.text('Conectar'));
    await tester.tap(find.text('Conectar'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Escribe la IP de la PC'), findsOneWidget);
  });

  testWidgets('el reponedor ve sus accesos, pero no los del administrador', (tester) async {
    final usuario = Usuario(id: nuevoId(), nombre: 'Rubén', rol: Rol.reponedor, actualizadoEn: '');
    await tester.pumpWidget(await app({
      'url_servidor': 'http://127.0.0.1:1',
      'token': 'x',
      'usuario': jsonEncode(usuario.toJson()),
    }));
    await tester.pump();
    expect(find.text('Hola, Rubén'), findsOneWidget);
    expect(find.text('Entrada de mercadería'), findsOneWidget);
    expect(find.text('Productos'), findsOneWidget);
    expect(find.text('Usuarios'), findsNothing);
    expect(find.text('Importar CSV'), findsNothing);
    // Deja que termine la consulta de contadores (no hay servidor en la prueba).
    await tester.pump(const Duration(seconds: 6));
  });
}
