import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../comun/widgets.dart';
import '../../nucleo/proveedores.dart';
import '../productos/pantalla_editar_producto.dart';

/// Escanea un código de barras con la cámara (sin internet, RF-07).
/// También permite escribirlo a mano. Devuelve el código leído.
class PantallaEscaner extends StatefulWidget {
  const PantallaEscaner({super.key, this.titulo = 'Escanear código'});
  final String titulo;

  /// Abre el escáner y devuelve el código, o `null` si se canceló.
  static Future<String?> abrir(BuildContext context, {String titulo = 'Escanear código'}) =>
      Navigator.push<String>(
        context,
        MaterialPageRoute(builder: (_) => PantallaEscaner(titulo: titulo)),
      );

  @override
  State<PantallaEscaner> createState() => _PantallaEscanerState();
}

class _PantallaEscanerState extends State<PantallaEscaner> {
  final _controlador = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.qrCode,
    ],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final _manual = TextEditingController();
  bool _listo = false;

  @override
  void dispose() {
    _controlador.dispose();
    _manual.dispose();
    super.dispose();
  }

  void _devolver(String codigo) {
    final c = codigo.trim();
    if (_listo || c.isEmpty) return;
    _listo = true;
    HapticFeedback.mediumImpact();
    Navigator.pop(context, c);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo),
        actions: [
          IconButton(
            tooltip: 'Linterna',
            icon: const Icon(Icons.flashlight_on_outlined),
            onPressed: () => _controlador.toggleTorch(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _controlador,
                  onDetect: (captura) {
                    for (final b in captura.barcodes) {
                      if (b.rawValue != null) return _devolver(b.rawValue!);
                    }
                  },
                  errorBuilder: (context, error) => VistaError(
                    error.errorCode == MobileScannerErrorCode.permissionDenied
                        ? 'Sin permiso para usar la cámara. Actívalo en Ajustes, '
                            'o escribe el código abajo.'
                        : 'No se pudo abrir la cámara. Escribe el código abajo.',
                  ),
                ),
                // Guía visual del área de lectura.
                Center(
                  child: Container(
                    width: 280,
                    height: 150,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _manual,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'O escribe el código',
                      prefixIcon: Icon(Icons.keyboard_outlined),
                    ),
                    onSubmitted: _devolver,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  iconSize: 28,
                  onPressed: () => _devolver(_manual.text),
                  icon: const Icon(Icons.check),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Escanea y busca el producto. Si el código no existe y el usuario puede
/// crear productos, ofrece crearlo con el código ya llenado (RF-08).
Future<Producto?> escanearProducto(BuildContext context, WidgetRef ref) async {
  final codigo = await PantallaEscaner.abrir(context);
  if (codigo == null || !context.mounted) return null;

  Producto? producto;
  final ok = await intentar(context, () async {
    producto = await ref.read(apiProvider).productoPorCodigo(codigo);
  });
  if (!ok || !context.mounted) return null;
  if (producto != null) return producto;

  if (!ref.read(sesionProvider).puede(Permiso.crearProducto)) {
    mostrarMensaje(context, 'No hay ningún producto con el código $codigo', error: true);
    return null;
  }
  final crear = await confirmar(
    context,
    'Producto nuevo',
    'El código $codigo no está registrado. ¿Quieres crear el producto?',
    si: 'Crear producto',
  );
  if (!crear || !context.mounted) return null;
  return Navigator.push<Producto>(
    context,
    MaterialPageRoute(builder: (_) => PantallaEditarProducto(codigoInicial: codigo)),
  );
}
