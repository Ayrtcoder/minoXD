import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';
import '../escaner/pantalla_escaner.dart';

/// Crear o editar un producto (RF-01). El reponedor no ve los precios.
class PantallaEditarProducto extends ConsumerStatefulWidget {
  const PantallaEditarProducto({super.key, this.producto, this.codigoInicial});

  /// `null` para crear uno nuevo.
  final Producto? producto;
  final String? codigoInicial;

  @override
  ConsumerState<PantallaEditarProducto> createState() => _PantallaEditarProductoState();
}

class _PantallaEditarProductoState extends ConsumerState<PantallaEditarProducto> {
  final _form = GlobalKey<FormState>();
  late final _codigo = TextEditingController(text: widget.producto?.codigoBarras ?? widget.codigoInicial);
  late final _nombre = TextEditingController(text: widget.producto?.nombre);
  late final _precioVenta = TextEditingController(
      text: widget.producto == null || widget.producto!.sinPrecio ? '' : centimosATexto(widget.producto!.precioVenta));
  late final _precioCompra = TextEditingController(
      text: (widget.producto?.precioCompra ?? 0) > 0 ? centimosATexto(widget.producto!.precioCompra!) : '');
  late final _stockMinimo = TextEditingController(
      text: widget.producto == null ? '' : formatearCantidad(widget.producto!.stockMinimo));
  late String? _categoriaId = widget.producto?.categoriaId;
  late String? _proveedorId = widget.producto?.proveedorId;
  late Unidad _unidad = widget.producto?.unidad ?? Unidad.unidad;
  late bool _activo = widget.producto?.activo ?? true;
  bool _guardando = false;

  bool get _editando => widget.producto != null;

  @override
  void initState() {
    super.initState();
    for (final c in [_precioVenta, _precioCompra]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [_codigo, _nombre, _precioVenta, _precioCompra, _stockMinimo]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _escanearCodigo() async {
    final c = await PantallaEscaner.abrir(context, titulo: 'Código del producto');
    if (c != null) setState(() => _codigo.text = c);
  }

  Future<void> _generarCodigo() async {
    await intentar(context, () async {
      final c = await ref.read(apiProvider).generarCodigoInterno();
      setState(() => _codigo.text = c);
    });
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final puedePrecios = ref.read(sesionProvider).puede(Permiso.cambiarPrecios);
    final datos = <String, dynamic>{
      if (!_editando) 'id': nuevoId(),
      'codigoBarras': _codigo.text.trim(),
      'nombre': _nombre.text.trim(),
      'categoriaId': _categoriaId,
      'unidad': _unidad.codigo,
      'stockMinimo': leerCantidad(_stockMinimo.text) ?? 0,
      'proveedorId': _proveedorId,
      if (puedePrecios) 'precioVenta': leerSoles(_precioVenta.text) ?? 0,
      if (puedePrecios) 'precioCompra': leerSoles(_precioCompra.text) ?? 0,
      if (_editando && ref.read(sesionProvider).usuario!.rol == Rol.admin) 'activo': _activo,
    };
    setState(() => _guardando = true);
    final api = ref.read(apiProvider);
    Producto? guardado;
    final ok = await intentar(context, () async {
      guardado = _editando
          ? await api.actualizarProducto(widget.producto!.id, datos)
          : await api.crearProducto(datos);
    });
    if (!mounted) return;
    setState(() => _guardando = false);
    if (ok) {
      mostrarMensaje(context, _editando ? 'Cambios guardados' : 'Producto creado');
      Navigator.pop(context, guardado);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesion = ref.watch(sesionProvider);
    final puedePrecios = sesion.puede(Permiso.cambiarPrecios);
    final categorias = ref.watch(categoriasProvider).value ?? const <Categoria>[];
    final proveedores = ref.watch(proveedoresProvider).value ?? const <Proveedor>[];

    final venta = leerSoles(_precioVenta.text);
    final compra = leerSoles(_precioCompra.text);
    final margen = venta != null && compra != null && compra > 0
        ? calcularMargen(precioCompra: compra, precioVenta: venta)
        : null;

    String? requerido(String? v) => (v ?? '').trim().length < 2 ? 'Escribe el nombre' : null;

    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar producto' : 'Nuevo producto')),
      body: AbsorbPointer(
        absorbing: _guardando,
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _codigo,
                decoration: InputDecoration(
                  labelText: 'Código de barras (opcional)',
                  helperText: 'Si no tiene (pan, fruta), genera un código interno',
                  suffixIcon: IconButton(
                    tooltip: 'Escanear',
                    icon: const Icon(Icons.qr_code_scanner),
                    onPressed: _escanearCodigo,
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _generarCodigo,
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Generar código interno'),
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nombre,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Ej.: Inca Kola 500 ml'),
                validator: requerido,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: categorias.any((c) => c.id == _categoriaId) ? _categoriaId : null,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Sin categoría')),
                  for (final c in categorias) DropdownMenuItem(value: c.id, child: Text(c.nombre)),
                ],
                onChanged: (v) => _categoriaId = v,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<Unidad>(
                initialValue: _unidad,
                decoration: const InputDecoration(labelText: 'Se vende por'),
                items: [for (final u in Unidad.values) DropdownMenuItem(value: u, child: Text(u.etiqueta))],
                onChanged: (v) => setState(() => _unidad = v!),
              ),
              const SizedBox(height: 16),
              if (puedePrecios) ...[
                Row(children: [
                  Expanded(
                    child: TextFormField(
                      controller: _precioCompra,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: formatoDinero,
                      decoration: const InputDecoration(labelText: 'Precio de compra', prefixText: 'S/ '),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _precioVenta,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: formatoDinero,
                      decoration: const InputDecoration(labelText: 'Precio de venta', prefixText: 'S/ '),
                      validator: (v) => leerSoles(v ?? '') == null ? 'Escribe el precio' : null,
                    ),
                  ),
                ]),
                if (margen != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Ganancia: ${formatearSoles(margen.centimos)} por ${_unidad.etiqueta.toLowerCase()} '
                      '(${margen.porcentaje!.toStringAsFixed(1)}%)',
                      style: TextStyle(
                        color: margen.centimos < 0 ? Theme.of(context).colorScheme.error : null,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
              ] else if (!_editando)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text('El administrador pondrá los precios.'),
                ),
              TextFormField(
                controller: _stockMinimo,
                keyboardType: TextInputType.numberWithOptions(decimal: _unidad.admiteDecimales),
                inputFormatters: _unidad.admiteDecimales ? formatoDecimal : formatoEntero,
                decoration: InputDecoration(
                  labelText: 'Stock mínimo (${_unidad.abreviatura})',
                  helperText: 'Se avisa cuando queda esta cantidad o menos',
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                initialValue: proveedores.any((p) => p.id == _proveedorId) ? _proveedorId : null,
                decoration: const InputDecoration(labelText: 'Proveedor (opcional)'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Ninguno')),
                  for (final p in proveedores) DropdownMenuItem(value: p.id, child: Text(p.nombre)),
                ],
                onChanged: (v) => _proveedorId = v,
              ),
              if (_editando && sesion.usuario!.rol == Rol.admin) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Producto activo'),
                  subtitle: const Text('Desactívalo en lugar de borrarlo: se conserva su historial'),
                  value: _activo,
                  onChanged: (v) => setState(() => _activo = v),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _guardar,
                icon: _guardando
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.save_outlined),
                label: Text(_editando ? 'Guardar cambios' : 'Crear producto'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
