import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';

/// Importar productos desde un CSV guardado en Excel (RF-30). Primero muestra
/// la vista previa con los errores; luego importa solo las filas válidas.
class PantallaImportar extends ConsumerStatefulWidget {
  const PantallaImportar({super.key});

  @override
  ConsumerState<PantallaImportar> createState() => _PantallaImportarState();
}

class _PantallaImportarState extends ConsumerState<PantallaImportar> {
  String? _nombreArchivo;
  List<int>? _bytes;
  ResultadoImportacion? _previa;
  bool _trabajando = false;

  Future<void> _elegirArchivo() async {
    final archivos = await FilePicker.pickFiles(
      dialogTitle: 'Elige el archivo CSV',
      type: FileType.custom,
      allowedExtensions: const ['csv', 'txt'],
    );
    if (archivos.isEmpty || !mounted) return;
    final archivo = archivos.first;
    setState(() {
      _trabajando = true;
      _previa = null;
    });
    await intentar(context, () async {
      final bytes = await archivo.readAsBytes();
      final previa = await ref.read(apiProvider).importarPrevia(bytes);
      setState(() {
        _nombreArchivo = archivo.name;
        _bytes = bytes;
        _previa = previa;
      });
    });
    if (mounted) setState(() => _trabajando = false);
  }

  Future<void> _importar() async {
    final previa = _previa!;
    if (previa.errores.isNotEmpty &&
        !await confirmar(context, 'Hay filas con errores',
            'Se importarán ${previa.validas.length} productos y se saltarán '
                '${previa.errores.length} filas con errores. ¿Continuar?',
            si: 'Importar')) {
      return;
    }
    if (!mounted) return;
    setState(() => _trabajando = true);
    ResultadoImportacion? r;
    final ok = await intentar(context, () async {
      r = await ref.read(apiProvider).importarConfirmar(_bytes!);
    });
    if (!mounted) return;
    setState(() => _trabajando = false);
    if (ok) {
      ref.invalidate(categoriasProvider);
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Importación terminada'),
          content: Text('Se importaron ${r!.importadas} productos.'),
          actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Aceptar'))],
        ),
      );
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final previa = _previa;
    final colores = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Importar productos (CSV)')),
      body: AbsorbPointer(
        absorbing: _trabajando,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'En Excel, guarda la lista como CSV con estas columnas en la primera fila:\n\n'
                  'codigo; nombre; categoria; unidad; precio_compra; precio_venta; '
                  'stock_inicial; fecha_vencimiento; stock_minimo\n\n'
                  'Precios como 3,50 y fechas como 31/12/2026. '
                  'Después pasa el archivo al celular (por cable, WhatsApp o correo).',
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _elegirArchivo,
              icon: _trabajando
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.upload_file),
              label: Text(_nombreArchivo == null ? 'Elegir archivo CSV' : 'Elegir otro archivo'),
            ),
            if (previa != null) ...[
              const SizedBox(height: 24),
              Text(_nombreArchivo!, style: Theme.of(context).textTheme.titleMedium),
              Text('${previa.filasLeidas} filas leídas · ${previa.validas.length} válidas · '
                  '${previa.errores.length} con errores'),
              if (previa.errores.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  color: colores.errorContainer,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Text('Errores (estas filas no se importarán)',
                          style: TextStyle(color: colores.onErrorContainer, fontWeight: FontWeight.bold)),
                    ),
                    for (final e in previa.errores)
                      ListTile(
                        dense: true,
                        textColor: colores.onErrorContainer,
                        leading: Icon(Icons.error_outline, color: colores.onErrorContainer),
                        title: Text('$e'),
                      ),
                  ]),
                ),
              ],
              if (previa.validas.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Se importarán:', style: Theme.of(context).textTheme.titleSmall),
                for (final f in previa.validas.take(50))
                  ListTile(
                    dense: true,
                    title: Text(f.nombre),
                    subtitle: Text('${f.categoria} · ${f.codigo ?? 'código interno'}'),
                    trailing: Text('${formatearSoles(f.precioVenta)}\nstock ${formatearCantidad(f.stockInicial)}',
                        textAlign: TextAlign.end),
                  ),
                if (previa.validas.length > 50) Text('... y ${previa.validas.length - 50} más'),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _importar,
                  icon: const Icon(Icons.check),
                  label: Text('Importar ${previa.validas.length} productos'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
