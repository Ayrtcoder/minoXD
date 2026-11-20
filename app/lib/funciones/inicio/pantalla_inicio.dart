import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';
import '../../nucleo/tema.dart';
import '../categorias/pantalla_categorias.dart';
import '../escaner/pantalla_escaner.dart';
import '../importar/pantalla_importar.dart';
import '../inventario/pantalla_entrada.dart';
import '../productos/pantalla_detalle_producto.dart';
import '../productos/pantalla_productos.dart';
import '../usuarios/pantalla_usuarios.dart';

/// Contadores de alertas para el inicio (las alertas completas son de la Fase 3).
final _contadoresProvider = FutureProvider.autoDispose<({int stockBajo, int? porVencer})>((ref) async {
  final api = ref.watch(apiProvider);
  final sesion = ref.watch(sesionProvider);
  final verVencer = sesion.puede(Permiso.verAlertasVencimiento);
  // Las dos consultas a la vez; si una falla, se informa un solo error.
  final totales = await Future.wait([
    api.productos(filtro: FiltroProductos.stockBajo, limite: 1),
    if (verVencer) api.productos(filtro: FiltroProductos.porVencer, limite: 1),
  ]);
  return (stockBajo: totales[0].total, porVencer: verVencer ? totales[1].total : null);
});

class PantallaInicio extends ConsumerWidget {
  const PantallaInicio({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesion = ref.watch(sesionProvider);
    final usuario = sesion.usuario!;
    final contadores = ref.watch(_contadoresProvider);

    Future<void> ir(Widget pantalla) async {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
      ref.invalidate(_contadoresProvider);
    }

    Future<void> escanear() async {
      final p = await escanearProducto(context, ref);
      if (p != null && context.mounted) ir(PantallaDetalleProducto(productoId: p.id));
    }

    final acciones = <(IconData, String, VoidCallback)>[
      if (sesion.puede(Permiso.verProductos)) (Icons.inventory_2_outlined, 'Productos', () => ir(const PantallaProductos())),
      if (sesion.puede(Permiso.verProductos)) (Icons.qr_code_scanner, 'Escanear', escanear),
      if (sesion.puede(Permiso.registrarEntrada))
        (Icons.local_shipping_outlined, 'Entrada de mercadería', () => ir(const PantallaEntrada())),
      if (sesion.puede(Permiso.gestionarCategorias)) (Icons.label_outline, 'Categorías', () => ir(const PantallaCategorias())),
      if (sesion.puede(Permiso.gestionarUsuarios)) (Icons.group_outlined, 'Usuarios', () => ir(const PantallaUsuarios())),
      if (sesion.puede(Permiso.importarCsv)) (Icons.upload_file, 'Importar CSV', () => ir(const PantallaImportar())),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mino'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (opcion) async {
              final notifier = ref.read(sesionProvider.notifier);
              if (opcion == 'salir') {
                await notifier.cerrarSesion();
              } else if (opcion == 'servidor' &&
                  await confirmar(context, 'Cambiar de servidor',
                      'Se cerrará la sesión y se olvidará el servidor (${sesion.urlServidor}).')) {
                await notifier.olvidarServidor();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text('${usuario.nombre} · ${usuario.rol.etiqueta}')),
              const PopupMenuItem(value: 'salir', child: Text('Cambiar de usuario')),
              const PopupMenuItem(value: 'servidor', child: Text('Cambiar de servidor')),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(_contadoresProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Hola, ${usuario.nombre}', style: Theme.of(context).textTheme.headlineSmall),
            Text(usuario.rol.etiqueta),
            const SizedBox(height: 16),
            contadores.when(
              loading: () => const SizedBox(height: 96, child: Cargando()),
              error: (e, _) => VistaError(e, reintentar: () => ref.invalidate(_contadoresProvider)),
              data: (c) => Row(children: [
                Expanded(
                  child: _Contador(
                    titulo: 'Stock bajo',
                    valor: c.stockBajo,
                    icono: Icons.trending_down,
                    alTocar: () => ir(const PantallaProductos(filtroInicial: FiltroProductos.stockBajo)),
                  ),
                ),
                if (c.porVencer != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Contador(
                      titulo: 'Por vencer',
                      valor: c.porVencer!,
                      icono: Icons.event_busy_outlined,
                      alTocar: () => ir(const PantallaProductos(filtroInicial: FiltroProductos.porVencer)),
                    ),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                for (final (icono, texto, accion) in acciones)
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: accion,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(icono, size: 40, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 8),
                          Text(texto, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
            if (sesion.puede(Permiso.registrarVentas)) ...[
              const SizedBox(height: 16),
              const Card(
                child: ListTile(
                  leading: Icon(Icons.point_of_sale),
                  title: Text('Ventas y caja'),
                  subtitle: Text('Llegan en la Fase 2'),
                  enabled: false,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador({required this.titulo, required this.valor, required this.icono, required this.alTocar});
  final String titulo;
  final int valor;
  final IconData icono;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final hay = valor > 0;
    return Card(
      color: hay ? colores.errorContainer : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Icon(icono, color: hay ? colores.onErrorContainer : colores.correcto),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$valor', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: hay ? colores.onErrorContainer : null)),
                Text(titulo, style: TextStyle(color: hay ? colores.onErrorContainer : null)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
