import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../comun/widgets.dart';
import '../../nucleo/cliente_api.dart';
import '../../nucleo/descubrimiento.dart';
import '../../nucleo/proveedores.dart';

/// Primera vez: buscar el servidor en la red o escribir su IP.
class PantallaConexion extends ConsumerStatefulWidget {
  const PantallaConexion({super.key});

  @override
  ConsumerState<PantallaConexion> createState() => _PantallaConexionState();
}

class _PantallaConexionState extends ConsumerState<PantallaConexion> {
  final _ip = TextEditingController();
  List<ServidorEncontrado>? _encontrados;
  bool _buscando = false;
  bool _probando = false;
  String? _errorBusqueda;

  @override
  void initState() {
    super.initState();
    _buscar();
  }

  @override
  void dispose() {
    _ip.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    setState(() {
      _buscando = true;
      _errorBusqueda = null;
    });
    try {
      final r = await buscarServidores();
      // Solo se muestran los que responden de verdad (Android puede recordar
      // anuncios viejos de un servidor que ya se cerró).
      final vivos = await Future.wait(r.map((s) async {
        try {
          await ClienteApi.probar(s.url);
          return s;
        } catch (_) {
          return null;
        }
      }));
      if (mounted) setState(() => _encontrados = vivos.nonNulls.toList());
    } catch (e) {
      if (mounted) setState(() => _errorBusqueda = 'No se pudo buscar en la red ($e)');
    } finally {
      if (mounted) setState(() => _buscando = false);
    }
  }

  Future<void> _conectar(String url) async {
    setState(() => _probando = true);
    try {
      final tienda = await ClienteApi.probar(url);
      await ref.read(sesionProvider.notifier).elegirServidor(url);
      if (mounted) mostrarMensaje(context, 'Conectado a $tienda');
    } catch (e) {
      if (mounted) mostrarMensaje(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _probando = false);
    }
  }

  void _conectarManual() {
    final url = normalizarDireccion(_ip.text);
    if (url == null) {
      mostrarMensaje(context, 'Escribe la IP de la PC, por ejemplo 192.168.1.45', error: true);
      return;
    }
    _conectar(url);
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Conectar con el servidor')),
      body: AbsorbPointer(
        absorbing: _probando,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Buscando en la red WiFi', style: textos.titleMedium),
            const SizedBox(height: 4),
            const Text('La PC con el servidor Mino debe estar encendida y en el mismo WiFi.'),
            const SizedBox(height: 12),
            if (_buscando)
              const Padding(padding: EdgeInsets.all(16), child: Cargando(texto: 'Buscando...'))
            else if (_errorBusqueda != null)
              Text(_errorBusqueda!)
            else if (_encontrados != null && _encontrados!.isEmpty)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.search_off),
                  title: Text('No se encontró ningún servidor'),
                  subtitle: Text('Escribe la IP de la PC aquí abajo.'),
                ),
              )
            else
              for (final s in _encontrados ?? <ServidorEncontrado>[])
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.dns_outlined),
                    title: Text(s.nombre),
                    subtitle: Text(s.url),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _conectar(s.url),
                  ),
                ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _buscando ? null : _buscar,
              icon: const Icon(Icons.refresh),
              label: const Text('Buscar otra vez'),
            ),
            const Divider(height: 40),
            Text('O escribe la IP de la PC', style: textos.titleMedium),
            const SizedBox(height: 4),
            const Text('Aparece al abrir el servidor ("Desde el celular: ..."). '
                'En el emulador de Android Studio usa 10.0.2.2'),
            const SizedBox(height: 12),
            TextField(
              controller: _ip,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'IP del servidor',
                hintText: '192.168.1.45 o 192.168.1.45:8080',
                prefixIcon: Icon(Icons.lan_outlined),
              ),
              onSubmitted: (_) => _conectarManual(),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _conectarManual,
              icon: _probando
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.link),
              label: const Text('Conectar'),
            ),
          ],
        ),
      ),
    );
  }
}
