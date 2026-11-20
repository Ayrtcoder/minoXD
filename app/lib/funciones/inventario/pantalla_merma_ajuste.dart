import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';

enum _Tipo { merma, ajuste }

/// Salidas que no son ventas (RF-12): merma (vencido, roto, consumo interno)
/// o ajuste por conteo. Cada una exige un motivo.
class PantallaMermaAjuste extends ConsumerStatefulWidget {
  const PantallaMermaAjuste({super.key, required this.producto, this.lotes = const []});
  final Producto producto;
  final List<Lote> lotes;

  @override
  ConsumerState<PantallaMermaAjuste> createState() => _PantallaMermaAjusteState();
}

class _PantallaMermaAjusteState extends ConsumerState<PantallaMermaAjuste> {
  final _form = GlobalKey<FormState>();
  final _cantidad = TextEditingController();
  final _motivoOtro = TextEditingController();
  _Tipo _tipo = _Tipo.merma;
  String _motivo = motivosMerma.first;
  String? _loteId;
  bool _guardando = false;
  final _idSolicitud = nuevoId();

  Producto get p => widget.producto;

  @override
  void dispose() {
    _cantidad.dispose();
    _motivoOtro.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    final cantidad = leerCantidad(_cantidad.text)!;
    final api = ref.read(apiProvider);
    final motivoFinal = _tipo == _Tipo.ajuste
        ? (_motivoOtro.text.trim().isEmpty ? 'Ajuste por conteo' : _motivoOtro.text.trim())
        : _motivo == 'Otro'
            ? _motivoOtro.text.trim()
            : _motivo;

    setState(() => _guardando = true);
    Producto? actualizado;
    final ok = await intentar(context, () async {
      actualizado = _tipo == _Tipo.merma
          ? await api.registrarMerma(SolicitudMerma(
              id: _idSolicitud,
              productoId: p.id,
              cantidad: cantidad,
              motivo: motivoFinal,
              loteId: _loteId,
            ))
          : await api.registrarAjuste(SolicitudAjuste(
              id: _idSolicitud,
              productoId: p.id,
              cantidadContada: cantidad,
              motivo: motivoFinal,
            ));
    });
    if (!mounted) return;
    setState(() => _guardando = false);
    if (ok) {
      mostrarMensaje(context, 'Listo. Stock actual: ${formatearCantidad(actualizado!.stock, p.unidad)}');
      Navigator.pop(context, actualizado);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esMerma = _tipo == _Tipo.merma;
    final lotesConStock = widget.lotes.where((l) => l.cantidadActual > 0).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Merma o ajuste')),
      body: AbsorbPointer(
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
                  subtitle: Text('Stock en el sistema: ${formatearCantidad(p.stock, p.unidad)}'),
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<_Tipo>(
                segments: const [
                  ButtonSegment(value: _Tipo.merma, label: Text('Merma'), icon: Icon(Icons.delete_outline)),
                  ButtonSegment(value: _Tipo.ajuste, label: Text('Ajuste por conteo'), icon: Icon(Icons.fact_check_outlined)),
                ],
                selected: {_tipo},
                onSelectionChanged: (s) => setState(() => _tipo = s.first),
              ),
              const SizedBox(height: 8),
              Text(esMerma
                  ? 'Producto que se pierde: vencido, roto, consumo interno...'
                  : 'Cuenta lo que hay en el estante y escribe el total real. '
                      'El sistema calcula la diferencia.'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _cantidad,
                keyboardType: TextInputType.numberWithOptions(decimal: p.unidad.admiteDecimales),
                inputFormatters: p.unidad.admiteDecimales ? formatoDecimal : formatoEntero,
                style: const TextStyle(fontSize: 22),
                decoration: InputDecoration(
                  labelText: esMerma ? 'Cantidad que sale' : 'Cantidad contada',
                  suffixText: p.unidad.abreviatura,
                ),
                validator: (v) {
                  final c = leerCantidad(v ?? '', permitirDecimales: p.unidad.admiteDecimales);
                  if (c == null || (esMerma && c <= 0)) return 'Escribe la cantidad';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              if (esMerma) ...[
                const Text('Motivo'),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final m in [...motivosMerma, 'Otro'])
                    ChoiceChip(
                      label: Text(m),
                      selected: _motivo == m,
                      onSelected: (_) => setState(() => _motivo = m),
                    ),
                ]),
                if (_motivo == 'Otro') ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _motivoOtro,
                    decoration: const InputDecoration(labelText: 'Escribe el motivo'),
                    validator: (v) => (v ?? '').trim().isEmpty ? 'Indica el motivo' : null,
                  ),
                ],
                if (lotesConStock.length > 1) ...[
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String?>(
                    initialValue: _loteId,
                    decoration: const InputDecoration(labelText: '¿De qué lote?'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('El que vence primero')),
                      for (final l in lotesConStock)
                        DropdownMenuItem(
                          value: l.id,
                          child: Text('${formatearCantidad(l.cantidadActual, p.unidad)} · '
                              '${l.fechaVencimiento == null ? 'no vence' : 'vence ${formatearFecha(l.fechaVencimiento!)}'}'),
                        ),
                    ],
                    onChanged: (v) => _loteId = v,
                  ),
                ],
              ] else
                TextFormField(
                  controller: _motivoOtro,
                  decoration: const InputDecoration(
                    labelText: 'Motivo (opcional)',
                    hintText: 'Ajuste por conteo',
                  ),
                ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _guardar,
                icon: _guardando
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check),
                label: Text(esMerma ? 'Registrar merma' : 'Registrar ajuste'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
