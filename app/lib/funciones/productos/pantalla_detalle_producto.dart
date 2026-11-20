import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';
import '../../nucleo/tema.dart';
import '../inventario/pantalla_entrada.dart';
import '../inventario/pantalla_merma_ajuste.dart';
import 'pantalla_editar_producto.dart';

typedef _Detalle = ({Producto producto, List<Lote> lotes, List<Movimiento> movimientos});

final _detalleProvider = FutureProvider.autoDispose.family<_Detalle, String>((ref, id) async {
  final api = ref.watch(apiProvider);
  final (d, movs) = await (api.detalleProducto(id), api.movimientos(id)).wait;
  return (producto: d.producto, lotes: d.lotes, movimientos: movs);
});

/// Datos del producto, sus lotes con vencimientos y su historial (RF-04, RF-10, RF-13).
class PantallaDetalleProducto extends ConsumerWidget {
  const PantallaDetalleProducto({super.key, required this.productoId});
  final String productoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detalle = ref.watch(_detalleProvider(productoId));
    final sesion = ref.watch(sesionProvider);
    void recargar() => ref.invalidate(_detalleProvider(productoId));

    Future<void> ir(Widget pantalla) async {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
      recargar();
    }

    final producto = detalle.value?.producto;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Producto'),
        actions: [
          if (producto != null && sesion.puede(Permiso.editarProducto))
            IconButton(
              tooltip: 'Editar',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => ir(PantallaEditarProducto(producto: producto)),
            ),
        ],
      ),
      body: detalle.when(
        loading: () => const Cargando(),
        error: (e, _) => VistaError(e, reintentar: recargar),
        data: (d) => RefreshIndicator(
          onRefresh: () => ref.refresh(_detalleProvider(productoId).future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _Cabecera(d.producto, alCambiarFoto: recargar),
              const SizedBox(height: 16),
              _Acciones(producto: d.producto, lotes: d.lotes, ir: ir),
              const SizedBox(height: 16),
              _Lotes(d.producto, d.lotes),
              const SizedBox(height: 16),
              _Historial(d.producto, d.movimientos),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cabecera extends ConsumerWidget {
  const _Cabecera(this.p, {required this.alCambiarFoto});
  final Producto p;
  final VoidCallback alCambiarFoto;

  Future<void> _cambiarFoto(BuildContext context, WidgetRef ref) async {
    final origen = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Tomar foto'),
            onTap: () => Navigator.pop(c, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Elegir de la galería'),
            onTap: () => Navigator.pop(c, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (origen == null) return;
    final foto = await ImagePicker().pickImage(source: origen, maxWidth: 1024, maxHeight: 1024, imageQuality: 80);
    if (foto == null || !context.mounted) return;
    final ok = await intentar(context, () async {
      await ref.read(apiProvider).subirFoto(p.id, await foto.readAsBytes());
    });
    if (ok) alCambiarFoto();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider);
    final textos = Theme.of(context).textTheme;
    final colores = Theme.of(context).colorScheme;
    final margen = p.margen;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              GestureDetector(
                onTap: sesion.puede(Permiso.editarProducto) ? () => _cambiarFoto(context, ref) : null,
                child: Stack(children: [
                  FotoProducto(p, tamano: 96),
                  if (sesion.puede(Permiso.editarProducto))
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor: colores.primary,
                        child: Icon(Icons.photo_camera, size: 16, color: colores.onPrimary),
                      ),
                    ),
                ]),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.nombre, style: textos.titleLarge),
                  if (!p.activo)
                    Text('DESACTIVADO', style: TextStyle(color: colores.error, fontWeight: FontWeight.bold)),
                  Text(p.categoriaNombre ?? 'Sin categoría', style: textos.bodyMedium),
                  Text(p.codigoBarras ?? 'Sin código de barras', style: textos.bodySmall),
                ]),
              ),
            ]),
            const Divider(height: 28),
            Row(children: [
              Expanded(
                child: _Dato('Precio', p.sinPrecio ? 'Sin precio' : formatearSoles(p.precioVenta),
                    color: p.sinPrecio ? colores.error : null),
              ),
              Expanded(
                child: _Dato('Stock', formatearCantidad(p.stock, p.unidad),
                    color: p.stockBajo ? colores.alerta : colores.correcto),
              ),
              Expanded(child: _Dato('Mínimo', formatearCantidad(p.stockMinimo, p.unidad))),
            ]),
            if (sesion.puede(Permiso.verCostos) && p.precioCompra != null) ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _Dato('Costo', formatearSoles(p.precioCompra!))),
                Expanded(
                  child: _Dato(
                    'Ganancia',
                    margen == null
                        ? '—'
                        : '${formatearSoles(margen.centimos)}'
                            '${margen.porcentaje == null ? '' : ' (${margen.porcentaje!.toStringAsFixed(0)}%)'}',
                    color: (margen?.centimos ?? 0) < 0 ? colores.error : null,
                  ),
                ),
                const Spacer(),
              ]),
            ],
            if (p.stockBajo) ...[
              const SizedBox(height: 12),
              Text('Stock bajo: quedan ${formatearCantidad(p.stock, p.unidad)}',
                  style: TextStyle(color: colores.alerta, fontWeight: FontWeight.w600)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.titulo, this.valor, {this.color});
  final String titulo;
  final String valor;
  final Color? color;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo, style: Theme.of(context).textTheme.labelMedium),
        Text(valor, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
      ]);
}

class _Acciones extends ConsumerWidget {
  const _Acciones({required this.producto, required this.lotes, required this.ir});
  final Producto producto;
  final List<Lote> lotes;
  final Future<void> Function(Widget) ir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider);
    if (!producto.activo) return const SizedBox.shrink();
    return Row(children: [
      if (sesion.puede(Permiso.registrarEntrada))
        Expanded(
          child: FilledButton.icon(
            onPressed: () => ir(PantallaEntrada(producto: producto)),
            icon: const Icon(Icons.add_box_outlined),
            label: const Text('Entrada'),
          ),
        ),
      if (sesion.puede(Permiso.registrarEntrada) && sesion.puede(Permiso.registrarMermaYAjuste))
        const SizedBox(width: 12),
      if (sesion.puede(Permiso.registrarMermaYAjuste))
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => ir(PantallaMermaAjuste(producto: producto, lotes: lotes)),
            icon: const Icon(Icons.remove_circle_outline),
            label: const Text('Merma o ajuste'),
          ),
        ),
    ]);
  }
}

class _Lotes extends ConsumerWidget {
  const _Lotes(this.p, this.lotes);
  final Producto p;
  final List<Lote> lotes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verCostos = ref.watch(sesionProvider).puede(Permiso.verCostos);
    return Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text('Lotes (${lotes.length})', style: Theme.of(context).textTheme.titleMedium),
        ),
        if (lotes.isEmpty)
          const ListTile(title: Text('Sin stock. Registra una entrada de mercadería.')),
        for (final l in lotes)
          ListTile(
            dense: true,
            title: Text('${formatearCantidad(l.cantidadActual, p.unidad)} '
                'de ${formatearCantidad(l.cantidadInicial, p.unidad)}'),
            subtitle: Text('Ingresó ${formatearFecha(l.fechaIngreso)}'
                '${verCostos && l.precioCompra != null ? ' · costo ${formatearSoles(l.precioCompra!)}' : ''}'),
            trailing: l.fechaVencimiento == null
                ? const Text('No vence')
                : TextoVencimiento(l.fechaVencimiento!),
          ),
        const SizedBox(height: 8),
      ]),
    );
  }
}

class _Historial extends StatelessWidget {
  const _Historial(this.p, this.movimientos);
  final Producto p;
  final List<Movimiento> movimientos;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    return Card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text('Historial', style: Theme.of(context).textTheme.titleMedium),
        ),
        if (movimientos.isEmpty) const ListTile(title: Text('Todavía no hay movimientos')),
        for (final m in movimientos)
          ListTile(
            dense: true,
            leading: Icon(
              m.cantidad >= 0 ? Icons.arrow_downward : Icons.arrow_upward,
              color: m.cantidad >= 0 ? colores.correcto : colores.alerta,
            ),
            title: Text('${m.tipo.etiqueta}: ${m.cantidad > 0 ? '+' : ''}${formatearCantidad(m.cantidad, p.unidad)}'),
            subtitle: Text([
              m.usuarioNombre ?? '—',
              _fechaHora(m.fecha),
              ?m.motivo,
            ].join(' · ')),
          ),
        const SizedBox(height: 8),
      ]),
    );
  }

  static String _fechaHora(String iso) {
    final f = DateTime.tryParse(iso)?.toLocal();
    if (f == null) return iso;
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${dos(f.day)}/${dos(f.month)}/${f.year} ${dos(f.hour)}:${dos(f.minute)}';
  }
}
