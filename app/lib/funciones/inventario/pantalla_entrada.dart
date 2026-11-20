import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';
import '../escaner/pantalla_escaner.dart';
import '../productos/pantalla_productos.dart';

/// Entrada de mercadería (RF-10, RF-12):
/// 1. escanear el producto (si no existe, se crea ahí mismo);
/// 2. cantidad, vencimiento y, opcionalmente, precio de compra y proveedor;
/// 3. confirmar: se crea un lote nuevo y el stock sube.
///
/// Si se abre sin producto, al terminar queda lista para el siguiente.
class PantallaEntrada extends ConsumerStatefulWidget {
  const PantallaEntrada({super.key, this.producto});
  final Producto? producto;

  @override
  ConsumerState<PantallaEntrada> createState() => _PantallaEntradaState();
}

class _PantallaEntradaState extends ConsumerState<PantallaEntrada> {
  final _form = GlobalKey<FormState>();
  late Producto? _producto = widget.producto;
  final _cantidad = TextEditingController();
  final _precio = TextEditingController();
  DateTime? _vencimiento;
  String? _proveedorId;
  bool _guardando = false;

  /// Id de la solicitud: si se reintenta por un corte, el servidor no duplica.
  String _idSolicitud = nuevoId();

  @override
  void initState() {
    super.initState();
    _proveedorId = widget.producto?.proveedorId;
    if (_producto == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _escanear());
    }
  }

  @override
  void dispose() {
    _cantidad.dispose();
    _precio.dispose();
    super.dispose();
  }

  void _elegido(Producto? p) {
    if (p == null) return;
    if (!p.activo) {
      mostrarMensaje(context, '"${p.nombre}" está desactivado', error: true);
      return;
    }
    setState(() {
      _producto = p;
      _proveedorId = p.proveedorId;
      _idSolicitud = nuevoId();
    });
  }

  Future<void> _escanear() async => _elegido(await escanearProducto(context, ref));
  Future<void> _buscar() async => _elegido(await PantallaProductos.elegir(context));

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final f = await showDatePicker(
      context: context,
      initialDate: _vencimiento ?? hoy.add(const Duration(days: 30)),
      firstDate: hoy.subtract(const Duration(days: 30)),
      lastDate: hoy.add(const Duration(days: 365 * 10)),
      helpText: 'Fecha de vencimiento',
    );
    if (f != null) setState(() => _vencimiento = f);
  }

  Future<void> _guardar() async {
    final p = _producto!;
    if (!_form.currentState!.validate()) return;
    final solicitud = SolicitudEntrada(
      id: _idSolicitud,
      productoId: p.id,
      cantidad: leerCantidad(_cantidad.text)!,
      fechaVencimiento: _vencimiento == null ? null : fechaATexto(_vencimiento!),
      precioCompra: _precio.text.trim().isEmpty ? null : leerSoles(_precio.text),
      proveedorId: _proveedorId,
    );
    setState(() => _guardando = true);
    Producto? actualizado;
    final ok = await intentar(context, () async {
      actualizado = await ref.read(apiProvider).registrarEntrada(solicitud);
    });
    if (!mounted) return;
    setState(() => _guardando = false);
    if (!ok) return;

    mostrarMensaje(context,
        'Entrada registrada. Stock de ${p.nombre}: ${formatearCantidad(actualizado!.stock, p.unidad)}');
    if (widget.producto != null) {
      Navigator.pop(context, actualizado);
    } else {
      // Lista para el siguiente producto.
      setState(() {
        _producto = null;
        _cantidad.clear();
        _precio.clear();
        _vencimiento = null;
        _idSolicitud = nuevoId();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _producto;
    return Scaffold(
      appBar: AppBar(title: const Text('Entrada de mercadería')),
      body: p == null ? _elegirProducto() : _formulario(p),
    );
  }

  Widget _elegirProducto() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.qr_code_scanner, size: 72),
            const SizedBox(height: 16),
            const Text('Escanea el producto que llegó', style: TextStyle(fontSize: 18)),
            const SizedBox(height: 24),
            FilledButton.icon(onPressed: _escanear, icon: const Icon(Icons.qr_code_scanner), label: const Text('Escanear')),
            const SizedBox(height: 12),
            OutlinedButton.icon(onPressed: _buscar, icon: const Icon(Icons.search), label: const Text('Buscar por nombre')),
          ]),
        ),
      );

  Widget _formulario(Producto p) {
    final proveedores = ref.watch(proveedoresProvider).value ?? const <Proveedor>[];
    return AbsorbPointer(
      absorbing: _guardando,
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: FotoProducto(p),
                title: Text(p.nombre),
                subtitle: Text('Stock actual: ${formatearCantidad(p.stock, p.unidad)}'),
                trailing: widget.producto == null
                    ? IconButton(tooltip: 'Cambiar producto', icon: const Icon(Icons.swap_horiz), onPressed: _escanear)
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _cantidad,
              autofocus: true,
              keyboardType: TextInputType.numberWithOptions(decimal: p.unidad.admiteDecimales),
              inputFormatters: p.unidad.admiteDecimales ? formatoDecimal : formatoEntero,
              style: const TextStyle(fontSize: 22),
              decoration: InputDecoration(labelText: 'Cantidad que llegó', suffixText: p.unidad.abreviatura),
              validator: (v) {
                final c = leerCantidad(v ?? '', permitirDecimales: p.unidad.admiteDecimales);
                return c == null || c <= 0 ? 'Escribe la cantidad' : null;
              },
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _elegirFecha,
              icon: const Icon(Icons.event_outlined),
              label: Text(_vencimiento == null
                  ? 'Fecha de vencimiento (opcional)'
                  : 'Vence el ${formatearFecha(fechaATexto(_vencimiento!))}'),
            ),
            if (_vencimiento != null)
              TextButton(onPressed: () => setState(() => _vencimiento = null), child: const Text('No vence')),
            const SizedBox(height: 16),
            TextFormField(
              controller: _precio,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: formatoDinero,
              decoration: const InputDecoration(
                labelText: 'Precio de compra por unidad (opcional)',
                prefixText: 'S/ ',
              ),
              validator: (v) => (v ?? '').trim().isNotEmpty && leerSoles(v!) == null ? 'Precio no válido' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: proveedores.any((x) => x.id == _proveedorId) ? _proveedorId : null,
              decoration: const InputDecoration(labelText: 'Proveedor (opcional)'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Ninguno')),
                for (final x in proveedores) DropdownMenuItem(value: x.id, child: Text(x.nombre)),
              ],
              onChanged: (v) => _proveedorId = v,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _guardar,
              icon: _guardando
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check),
              label: const Text('Registrar entrada'),
            ),
          ],
        ),
      ),
    );
  }
}
