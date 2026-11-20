# Servidor Mino

Servidor en Dart (shelf + SQLite) que corre en la PC de la tienda. Los celulares se
conectan a él por el WiFi local, sin internet.

## Comandos (siempre desde la carpeta `server`)

| Comando | Qué hace |
| --- | --- |
| `dart run bin/demo.dart` | Carga ~290 productos, 9 categorías y 3 usuarios de prueba (solo si la base está vacía) |
| `dart run bin/demo.dart --reiniciar` | **Borra todo** y vuelve a cargar la demo |
| `dart run bin/servidor.dart` | Arranca el servidor en el puerto 8080 |
| `dart run bin/importar.dart ejemplos/productos_ejemplo.csv` | Vista previa de una importación CSV |
| `dart run bin/importar.dart <archivo.csv> --confirmar` | Importa las filas válidas |
| `dart test` | Corre las pruebas |

Opciones útiles: `--puerto 8081`, `--datos otra_carpeta`, `--silencioso`, `--no-mdns`, `-h`.

## Usuarios de la demo

| Usuario | Rol | PIN |
| --- | --- | --- |
| Administrador | Administrador | 1234 |
| Carla Cajera | Cajero | 1111 |
| Rubén Reponedor | Reponedor | 2222 |

Si arrancas el servidor sin cargar la demo, se crea solo "Administrador" con PIN 1234.

## Dónde se guardan los datos

En `server/datos/` (no se sube a git): `mino.db` es la base de datos SQLite y `fotos/`
tiene las fotos de los productos. Para empezar de cero, borra esa carpeta.

## Formato del CSV

Primera fila con los nombres de las columnas (separadas por `;` o `,`):

```
codigo;nombre;categoria;unidad;precio_compra;precio_venta;stock_inicial;fecha_vencimiento;stock_minimo
```

- Obligatorias: `nombre`, `precio_compra`, `precio_venta`.
- Precios como `3,50` o `3.50`. Fechas como `31/12/2026`.
- Unidad: `unidad`, `kg`, `litro` o `paquete` (vacía = unidad). Solo kg y litro admiten decimales.
- Sin código: se genera un código interno que empieza con 2.
- Ver `ejemplos/productos_ejemplo.csv` y `ejemplos/productos_con_errores.csv`.
- En Excel: guarda como "CSV UTF-8" o "CSV (delimitado por comas)"; ambos funcionan.
  Si los códigos se ven como `7,75E+12`, formatea esa columna como *Texto* antes de guardar.

## API (resumen)

Todas las respuestas son JSON; los errores llegan como `{"error": "mensaje"}`.
Las rutas están en `shared/lib/src/api/contrato.dart`.

| Método y ruta | Quién |
| --- | --- |
| `GET /api/salud`, `GET /api/sesion/usuarios`, `POST /api/sesion/login` | Público |
| `GET /api/productos?texto=&categoriaId=&filtro=stock_bajo\|por_vencer` | Todos |
| `GET /api/productos/codigo/<codigo>` · `GET /api/productos/<id>` · `.../movimientos` | Todos |
| `POST /api/productos` · `PUT /api/productos/<id>` · `PUT .../foto` | Admin, reponedor (sin precios) |
| `POST /api/inventario/entradas` · `mermas` · `ajustes` | Admin, reponedor |
| `GET/POST/PUT/DELETE /api/categorias` | Ver: todos · Cambiar: admin |
| `GET/POST/PUT /api/usuarios` | Admin |
| `POST /api/importacion/previa` · `confirmar` (cuerpo = archivo CSV) | Admin |
