import 'package:mino_shared/mino_shared.dart';
import 'package:sqlite3/sqlite3.dart';

/// Claves de la tabla `configuracion`.
abstract final class ClavesConfig {
  static const nombreTienda = 'nombre_tienda';
  static const diasAlertaVencimiento = 'dias_alerta_vencimiento';
  static const minutosCierreSesion = 'minutos_cierre_sesion';
  static const secretoJwt = 'secreto_jwt';
  static const siguienteCodigoInterno = 'siguiente_codigo_interno';
}

const _valoresPorDefecto = {
  ClavesConfig.nombreTienda: 'Minimarket Mino',
  ClavesConfig.diasAlertaVencimiento: '7',
  ClavesConfig.minutosCierreSesion: '15',
  ClavesConfig.siguienteCodigoInterno: '1',
};

class RepositorioConfiguracion {
  RepositorioConfiguracion(this._db);
  final Database _db;

  String? leer(String clave) {
    final r = _db.select('SELECT valor FROM configuracion WHERE clave = ?', [clave]);
    return r.isEmpty ? _valoresPorDefecto[clave] : r.first['valor'] as String;
  }

  int leerEntero(String clave) => int.tryParse(leer(clave) ?? '') ?? 0;

  void guardar(String clave, String valor) => _db.execute(
        '''INSERT INTO configuracion (clave, valor, actualizado_en) VALUES (?, ?, ?)
           ON CONFLICT(clave) DO UPDATE SET valor = excluded.valor,
             actualizado_en = excluded.actualizado_en''',
        [clave, valor, ahoraIso()],
      );

  /// Devuelve el número actual de un contador y lo incrementa.
  int tomarSiguiente(String clave) {
    final n = leerEntero(clave);
    guardar(clave, '${n + 1}');
    return n;
  }
}
