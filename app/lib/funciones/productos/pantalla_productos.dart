import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';
import '../escaner/pantalla_escaner.dart';
import 'pantalla_detalle_producto.dart';
import 'pantalla_editar_producto.dart';

/// Lista de productos con búsqueda, filtros y escaneo (RF-02).
///
/// Con [alElegir] funciona como selector: al tocar un producto lo devuelve.
class PantallaProductos extends ConsumerStatefulWidget {
  const PantallaProductos({super.key, this.filtroInicial = FiltroProductos.todos, this.alElegir});

  final FiltroProductos filtroInicial;
  final void Function(Producto)? alElegir;

  /// Abre la lista para elegir un producto.
  static Future<Producto?> elegir(BuildContext context) => Navigator.push<Producto>(
        context,
        MaterialPageRoute(
          builder: (c) => PantallaProductos(alElegir: (p) => Navigator.pop(c, p)),
        ),
      );

  @override
  ConsumerState<PantallaProductos> createState() => _PantallaProductosState();
}

class _PantallaProductosState extends ConsumerState<PantallaProductos> {
  static const _porPagina = 40;

  final _busqueda = TextEditingController();
  final _scroll = ScrollController();
  Timer? _espera;

  late FiltroProductos _filtro = widget.filtroInicial;
  String? _categoriaId;
  bool _inactivos = false;

  final _productos = <Producto>[];
  int _total = 0;
  bool _cargando = false;
  Object? _error;
  int _consulta = 0; // para descartar respuestas viejas

  bool get _seleccion => widget.alElegir != null;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) _cargarMas();
    });
    _recargar();
  }

  @override
  void dispose() {
    _espera?.cancel();
    _busqueda.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _recargar() async {
    final consulta = ++_consulta;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final r = await ref.read(apiProvider).productos(
            texto: _busqueda.text,
            categoriaId: _categoriaId,
            filtro: _filtro,
            inactivos: _inactivos,
            limite: _porPagina,
          );
      if (!mounted || consulta != _consulta) return;
      setState(() {
        _productos
          ..clear()
          ..addAll(r.productos);
        _total = r.total;
      });
    } catch (e) {
      if (mounted && consulta == _consulta) setState(() => _error = e);
    } finally {
      if (mounted && consulta == _consulta) setState(() => _cargando = false);
    }
  }

  Future<void> _cargarMas() async {
    if (_cargando || _productos.length >= _total) return;
    final consulta = _consulta;
    setState(() => _cargando = true);
    try {
      final r = await ref.read(apiProvider).productos(
            texto: _busqueda.text,
            categoriaId: _categoriaId,
            filtro: _filtro,
            inactivos: _inactivos,
            desde: _productos.length,
            limite: _porPagina,
          );
      if (mounted && consulta == _consulta) setState(() => _productos.addAll(r.productos));
    } catch (_) {
      // Se reintenta al seguir bajando.
    } finally {
      if (mounted && consulta == _consulta) setState(() => _cargando = false);
    }
  }

  void _alEscribir(String _) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 350), _recargar);
  }

  Future<void> _abrir(Producto p) async {
    if (_seleccion) return widget.alElegir!(p);
    await Navigator.push(context, MaterialPageRoute(builder: (_) => PantallaDetalleProducto(productoId: p.id)));
    _recargar();
  }

  Future<void> _escanear() async {
    final p = await escanearProducto(context, ref);
    if (p != null && mounted) _abrir(p);
  }

  Future<void> _crear() async {
    final p = await Navigator.push<Producto>(
        context, MaterialPageRoute(builder: (_) => const PantallaEditarProducto()));
    if (p != null && mounted) {
      _recargar();
      if (!_seleccion) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => PantallaDetalleProducto(productoId: p.id)));
      } else {
        widget.alElegir!(p);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesion = ref.watch(sesionProvider);
    final categorias = ref.watch(categoriasProvider).value ?? const <Categoria>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(_seleccion ? 'Elegir producto' : 'Productos'),
        actions: [
          if (sesion.puede(Permiso.gestionarCategorias) && !_seleccion)
            IconButton(
              tooltip: _inactivos ? 'Ocultar desactivados' : 'Ver desactivados',
              isSelected: _inactivos,
              icon: const Icon(Icons.visibility_off_outlined),
              selectedIcon: const Icon(Icons.visibility),
              onPressed: () {
                setState(() => _inactivos = !_inactivos);
                _recargar();
              },
            ),
        ],
      ),
      floatingActionButton: sesion.puede(Permiso.crearProducto)
          ? FloatingActionButton.extended(
              onPressed: _crear,
              icon: const Icon(Icons.add),
              label: const Text('Nuevo'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _busqueda,
                  onChanged: _alEscribir,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre, código o categoría',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _busqueda.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _busqueda.clear();
                              _recargar();
                            },
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: 'Escanear',
                iconSize: 28,
                onPressed: _escanear,
                icon: const Icon(Icons.qr_code_scanner),
              ),
            ]),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              children: [
                for (final (f, texto) in [
                  (FiltroProductos.todos, 'Todos'),
                  (FiltroProductos.stockBajo, 'Stock bajo'),
                  if (sesion.puede(Permiso.verAlertasVencimiento)) (FiltroProductos.porVencer, 'Por vencer'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(texto),
                      selected: _filtro == f,
                      onSelected: (_) {
                        setState(() => _filtro = f);
                        _recargar();
                      },
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      value: _categoriaId,
                      hint: const Text('Categoría'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('Todas las categorías')),
                        for (final c in categorias) DropdownMenuItem(value: c.id, child: Text(c.nombre)),
                      ],
                      onChanged: (v) {
                        setState(() => _categoriaId = v);
                        _recargar();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_cargando && _productos.isEmpty) const LinearProgressIndicator(),
          Expanded(child: _lista()),
        ],
      ),
    );
  }

  Widget _lista() {
    if (_error != null && _productos.isEmpty) return VistaError(_error!, reintentar: _recargar);
    if (!_cargando && _productos.isEmpty) {
      return const Center(child: Text('No se encontraron productos'));
    }
    final verCostos = ref.read(sesionProvider).puede(Permiso.verCostos);
    return RefreshIndicator(
      onRefresh: _recargar,
      child: ListView.separated(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: 96),
        itemCount: _productos.length + 1,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) {
          if (i == _productos.length) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: _productos.length < _total
                    ? const CircularProgressIndicator()
                    : Text('$_total producto${_total == 1 ? '' : 's'}'),
              ),
            );
          }
          final p = _productos[i];
          return ListTile(
            leading: FotoProducto(p),
            title: Text(
              p.nombre,
              style: TextStyle(decoration: p.activo ? null : TextDecoration.lineThrough),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text([
                  p.sinPrecio ? 'Sin precio' : formatearSoles(p.precioVenta),
                  if (verCostos && p.margen?.porcentaje != null)
                    'gana ${p.margen!.porcentaje!.toStringAsFixed(0)}%',
                  ?p.categoriaNombre,
                ].join(' · ')),
                if (p.proximoVencimiento != null && _filtro == FiltroProductos.porVencer)
                  TextoVencimiento(p.proximoVencimiento!),
              ],
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                EtiquetaStock(p),
                if (p.stockBajo)
                  Text('mín. ${formatearCantidad(p.stockMinimo)}',
                      style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            onTap: () => _abrir(p),
          );
        },
      ),
    );
  }
}
