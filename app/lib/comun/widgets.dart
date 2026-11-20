import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mino_shared/mino_shared.dart';

import '../nucleo/proveedores.dart';
import '../nucleo/tema.dart';

void mostrarMensaje(BuildContext context, String mensaje, {bool error = false}) {
  final colores = Theme.of(context).colorScheme;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(mensaje),
      backgroundColor: error ? colores.errorContainer : null,
      showCloseIcon: error,
      closeIconColor: error ? colores.onErrorContainer : null,
      duration: Duration(seconds: error ? 6 : 3),
    ));
}

Future<bool> confirmar(BuildContext context, String titulo, String mensaje,
    {String si = 'Sí', String no = 'Cancelar'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(titulo),
      content: Text(mensaje),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(no)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(si)),
      ],
    ),
  );
  return r ?? false;
}

class Cargando extends StatelessWidget {
  const Cargando({super.key, this.texto});
  final String? texto;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircularProgressIndicator(),
          if (texto != null) ...[const SizedBox(height: 16), Text(texto!)],
        ]),
      );
}

class VistaError extends StatelessWidget {
  const VistaError(this.error, {super.key, this.reintentar});
  final Object error;
  final VoidCallback? reintentar;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.cloud_off, size: 48, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 12),
            Text('$error', textAlign: TextAlign.center),
            if (reintentar != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: reintentar,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ]),
        ),
      );
}

/// Foto del producto (pedida al servidor con el token) o un ícono.
class FotoProducto extends ConsumerWidget {
  const FotoProducto(this.producto, {super.key, this.tamano = 48});
  final Producto producto;
  final double tamano;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colores = Theme.of(context).colorScheme;
    final icono = Container(
      width: tamano,
      height: tamano,
      color: colores.surfaceContainerHighest,
      child: Icon(Icons.inventory_2_outlined, size: tamano * 0.5, color: colores.onSurfaceVariant),
    );
    final foto = producto.foto;
    if (foto == null) return ClipRRect(borderRadius: BorderRadius.circular(8), child: icono);
    final api = ref.watch(apiProvider);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        api.urlFoto(foto),
        headers: api.cabecerasAuth,
        width: tamano,
        height: tamano,
        fit: BoxFit.cover,
        cacheWidth: (tamano * MediaQuery.devicePixelRatioOf(context)).round(),
        errorBuilder: (_, _, _) => icono,
      ),
    );
  }
}

/// Etiqueta de stock con color: rojo si está bajo, normal si no.
class EtiquetaStock extends StatelessWidget {
  const EtiquetaStock(this.producto, {super.key});
  final Producto producto;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final bajo = producto.stockBajo;
    return Text(
      formatearCantidad(producto.stock, producto.unidad),
      style: TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 16,
        color: bajo ? colores.alerta : colores.onSurface,
      ),
    );
  }
}

/// Texto del vencimiento con color según cuánto falta.
class TextoVencimiento extends StatelessWidget {
  const TextoVencimiento(this.fecha, {super.key, this.diasAlerta = 7, this.prefijo = 'Vence'});
  final String fecha;
  final int diasAlerta;
  final String prefijo;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final dias = diasHasta(fecha);
    final (texto, color) = dias < 0
        ? ('Vencido (${formatearFecha(fecha)})', colores.alerta)
        : dias == 0
            ? ('Vence hoy', colores.alerta)
            : dias <= diasAlerta
                ? ('$prefijo en $dias día${dias == 1 ? '' : 's'} (${formatearFecha(fecha)})', colores.aviso)
                : ('$prefijo ${formatearFecha(fecha)}', colores.onSurfaceVariant);
    return Text(texto, style: TextStyle(color: color, fontWeight: dias <= diasAlerta ? FontWeight.w600 : null));
  }
}

/// Solo números y un separador decimal (para cantidades y precios).
final formatoDecimal = [FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,3}'))];
final formatoDinero = [FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}'))];
final formatoEntero = [FilteringTextInputFormatter.digitsOnly];

/// Ejecuta [accion] mostrando el error si falla. Devuelve `true` si salió bien.
Future<bool> intentar(BuildContext context, Future<void> Function() accion) async {
  try {
    await accion();
    return true;
  } catch (e) {
    if (context.mounted) mostrarMensaje(context, '$e', error: true);
    return false;
  }
}
