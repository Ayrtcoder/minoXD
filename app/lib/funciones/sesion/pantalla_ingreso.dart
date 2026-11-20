import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';

final _usuariosIngresoProvider = FutureProvider.autoDispose<List<Usuario>>(
  (ref) => ref.watch(apiProvider).usuariosParaIngresar(),
);

/// Inicio de sesión: elegir el usuario y escribir el PIN.
class PantallaIngreso extends ConsumerStatefulWidget {
  const PantallaIngreso({super.key});

  @override
  ConsumerState<PantallaIngreso> createState() => _PantallaIngresoState();
}

class _PantallaIngresoState extends ConsumerState<PantallaIngreso> {
  Usuario? _elegido;

  @override
  Widget build(BuildContext context) {
    final usuarios = ref.watch(_usuariosIngresoProvider);
    final sesion = ref.watch(sesionProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_elegido == null ? '¿Quién eres?' : _elegido!.nombre),
        leading: _elegido == null
            ? null
            : IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _elegido = null)),
        actions: [
          if (_elegido == null)
            PopupMenuButton<String>(
              onSelected: (_) async {
                if (await confirmar(context, 'Cambiar de servidor',
                    'Se olvidará el servidor actual (${sesion.urlServidor}).')) {
                  await ref.read(sesionProvider.notifier).olvidarServidor();
                }
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'servidor', child: Text('Cambiar de servidor'))],
            ),
        ],
      ),
      body: _elegido != null
          ? _TecladoPin(usuario: _elegido!)
          : usuarios.when(
              loading: () => const Cargando(),
              error: (e, _) => VistaError(e, reintentar: () => ref.invalidate(_usuariosIngresoProvider)),
              data: (lista) => RefreshIndicator(
                onRefresh: () => ref.refresh(_usuariosIngresoProvider.future),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (sesion.aviso != null)
                      Card(
                        color: Theme.of(context).colorScheme.secondaryContainer,
                        child: ListTile(leading: const Icon(Icons.info_outline), title: Text(sesion.aviso!)),
                      ),
                    for (final u in lista)
                      Card(
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(child: Text(u.nombre.characters.first.toUpperCase())),
                          title: Text(u.nombre, style: const TextStyle(fontSize: 18)),
                          subtitle: Text(u.rol.etiqueta),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => setState(() => _elegido = u),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _TecladoPin extends ConsumerStatefulWidget {
  const _TecladoPin({required this.usuario});
  final Usuario usuario;

  @override
  ConsumerState<_TecladoPin> createState() => _TecladoPinState();
}

class _TecladoPinState extends ConsumerState<_TecladoPin> {
  String _pin = '';
  bool _enviando = false;
  String? _error;

  void _tecla(String t) {
    if (_enviando) return;
    HapticFeedback.selectionClick();
    setState(() {
      _error = null;
      if (t == '<') {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      } else if (_pin.length < 6) {
        _pin += t;
      }
    });
  }

  Future<void> _entrar() async {
    if (_pin.length < 4) {
      setState(() => _error = 'El PIN tiene de 4 a 6 dígitos');
      return;
    }
    setState(() => _enviando = true);
    try {
      await ref.read(sesionProvider.notifier).iniciarSesion(widget.usuario.id, _pin);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
      _pin = '';
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    Widget tecla(String t, {Widget? hijo}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: SizedBox(
              height: 64,
              child: FilledButton.tonal(
                onPressed: () => t == 'ok' ? _entrar() : _tecla(t),
                child: hijo ?? Text(t, style: const TextStyle(fontSize: 26)),
              ),
            ),
          ),
        );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Escribe tu PIN', textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 6; i++)
                  Container(
                    margin: const EdgeInsets.all(6),
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < _pin.length ? colores.primary : null,
                      border: Border.all(color: i < 4 || i < _pin.length ? colores.primary : colores.outlineVariant, width: 2),
                    ),
                  ),
              ],
            ),
            SizedBox(
              height: 48,
              child: Center(
                child: _enviando
                    ? const CircularProgressIndicator()
                    : Text(_error ?? '', textAlign: TextAlign.center, style: TextStyle(color: colores.error)),
              ),
            ),
            for (final fila in const [['1', '2', '3'], ['4', '5', '6'], ['7', '8', '9']])
              Row(children: [for (final t in fila) tecla(t)]),
            Row(children: [
              tecla('<', hijo: const Icon(Icons.backspace_outlined)),
              tecla('0'),
              tecla('ok', hijo: const Icon(Icons.login)),
            ]),
          ],
        ),
      ),
    );
  }
}
