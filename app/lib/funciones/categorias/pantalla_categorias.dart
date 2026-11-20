import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';

/// Categorías editables por el administrador (RF-03).
class PantallaCategorias extends ConsumerWidget {
  const PantallaCategorias({super.key});

  Future<void> _editar(BuildContext context, WidgetRef ref, [Categoria? c]) async {
    final nombre = await _pedirNombre(context, c?.nombre);
    if (nombre == null || !context.mounted) return;
    final api = ref.read(apiProvider);
    final ok = await intentar(context, () async {
      c == null ? await api.crearCategoria(nombre) : await api.renombrarCategoria(c.id, nombre);
    });
    if (ok) ref.invalidate(categoriasProvider);
  }

  Future<void> _eliminar(BuildContext context, WidgetRef ref, Categoria c) async {
    if (!await confirmar(context, 'Eliminar categoría', '¿Eliminar "${c.nombre}"?', si: 'Eliminar')) return;
    if (!context.mounted) return;
    final ok = await intentar(context, () => ref.read(apiProvider).eliminarCategoria(c.id));
    if (ok) ref.invalidate(categoriasProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categorias = ref.watch(categoriasProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Categorías')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editar(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Nueva'),
      ),
      body: categorias.when(
        loading: () => const Cargando(),
        error: (e, _) => VistaError(e, reintentar: () => ref.invalidate(categoriasProvider)),
        data: (lista) => lista.isEmpty
            ? const Center(child: Text('No hay categorías'))
            : ListView(
                padding: const EdgeInsets.only(bottom: 96),
                children: [
                  for (final c in lista)
                    ListTile(
                      leading: const Icon(Icons.label_outline),
                      title: Text(c.nombre),
                      subtitle: Text('${c.cantidadProductos} producto${c.cantidadProductos == 1 ? '' : 's'}'),
                      onTap: () => _editar(context, ref, c),
                      trailing: IconButton(
                        tooltip: 'Eliminar',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _eliminar(context, ref, c),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

Future<String?> _pedirNombre(BuildContext context, String? actual) {
  final control = TextEditingController(text: actual);
  return showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(actual == null ? 'Nueva categoría' : 'Renombrar categoría'),
      content: TextField(
        controller: control,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(labelText: 'Nombre'),
        onSubmitted: (v) => Navigator.pop(c, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(c, control.text.trim()), child: const Text('Guardar')),
      ],
    ),
  ).whenComplete(control.dispose);
}
