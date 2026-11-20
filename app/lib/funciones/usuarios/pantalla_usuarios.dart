import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';

final _usuariosProvider = FutureProvider.autoDispose<List<Usuario>>(
  (ref) => ref.watch(apiProvider).usuarios(),
);

/// El administrador crea, edita y desactiva usuarios y asigna su rol (RF-27).
class PantallaUsuarios extends ConsumerWidget {
  const PantallaUsuarios({super.key});

  Future<void> _editar(BuildContext context, WidgetRef ref, [Usuario? u]) async {
    final guardado = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogoUsuario(usuario: u),
    );
    if (guardado == true) ref.invalidate(_usuariosProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuarios = ref.watch(_usuariosProvider);
    final yo = ref.watch(usuarioActualProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editar(context, ref),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Nuevo'),
      ),
      body: usuarios.when(
        loading: () => const Cargando(),
        error: (e, _) => VistaError(e, reintentar: () => ref.invalidate(_usuariosProvider)),
        data: (lista) => ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            for (final u in lista)
              ListTile(
                leading: CircleAvatar(child: Text(u.nombre.characters.first.toUpperCase())),
                title: Text(
                  u.id == yo.id ? '${u.nombre} (tú)' : u.nombre,
                  style: TextStyle(decoration: u.activo ? null : TextDecoration.lineThrough),
                ),
                subtitle: Text(u.activo ? u.rol.etiqueta : '${u.rol.etiqueta} · desactivado'),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => _editar(context, ref, u),
              ),
          ],
        ),
      ),
    );
  }
}

class _DialogoUsuario extends ConsumerStatefulWidget {
  const _DialogoUsuario({this.usuario});
  final Usuario? usuario;

  @override
  ConsumerState<_DialogoUsuario> createState() => _DialogoUsuarioState();
}

class _DialogoUsuarioState extends ConsumerState<_DialogoUsuario> {
  final _form = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.usuario?.nombre);
  final _pin = TextEditingController();
  late Rol _rol = widget.usuario?.rol ?? Rol.cajero;
  late bool _activo = widget.usuario?.activo ?? true;
  bool _guardando = false;

  bool get _nuevo => widget.usuario == null;

  @override
  void dispose() {
    _nombre.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final api = ref.read(apiProvider);
    final ok = await intentar(context, () async {
      if (_nuevo) {
        await api.crearUsuario(nombre: _nombre.text.trim(), rol: _rol, pin: _pin.text);
      } else {
        await api.actualizarUsuario(widget.usuario!.id,
            nombre: _nombre.text.trim(), rol: _rol, activo: _activo, pin: _pin.text);
      }
    });
    if (!mounted) return;
    setState(() => _guardando = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_nuevo ? 'Nuevo usuario' : 'Editar usuario'),
      content: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: (v) => (v ?? '').trim().length < 2 ? 'Escribe el nombre' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<Rol>(
              initialValue: _rol,
              decoration: const InputDecoration(labelText: 'Rol'),
              items: [for (final r in Rol.values) DropdownMenuItem(value: r, child: Text(r.etiqueta))],
              onChanged: (v) => setState(() => _rol = v!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _pin,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: formatoEntero,
              decoration: InputDecoration(
                labelText: _nuevo ? 'PIN (4 a 6 dígitos)' : 'PIN nuevo (vacío = no cambiar)',
              ),
              validator: (v) {
                final t = v ?? '';
                if (!_nuevo && t.isEmpty) return null;
                return RegExp(r'^\d{4,6}$').hasMatch(t) ? null : 'De 4 a 6 dígitos';
              },
            ),
            if (!_nuevo)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Activo'),
                value: _activo,
                onChanged: (v) => setState(() => _activo = v),
              ),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: _guardando
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Guardar'),
        ),
      ],
    );
  }
}
