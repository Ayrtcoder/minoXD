# Mino – Requisitos de la app de inventario y ventas

Versión: 20 de noviembre de 2026

## Resumen

Mino es una app Android para administrar los productos, el stock y las ventas del minimarket Mino. La usan varios celulares a la vez, conectados por una red WiFi local de la tienda, sin necesidad de internet.

- **Objetivo:** saber en todo momento qué hay, cuánto queda, qué se vence y cuánto se vendió y ganó.
- **Usuarios:** administrador (dueño), cajeros y reponedores, cada uno con sus permisos.
- **Claves:** escáner de códigos de barras con la cámara, alertas de stock bajo y de vencimiento, ventas que descuentan stock automáticamente.
- **Moneda:** soles (S/), Perú.

Contexto: es un proyecto de clase. Debe funcionar de verdad en una demo con 2 celulares y una PC, pero sin las exigencias de un sistema comercial.

## Usuarios y roles

Hay tres roles. El administrador puede hacer todo; cajeros y reponedores solo ven lo que necesitan para su trabajo. Cada usuario entra con su nombre y un PIN de 4 a 6 dígitos, para que el cambio de turno sea rápido.

| Acción | Administrador | Cajero | Reponedor |
| --- | --- | --- | --- |
| Ver productos, precios y stock | Sí | Sí | Sí |
| Crear y editar productos | Sí | No | Solo datos básicos, sin precios |
| Cambiar precios de venta | Sí | No | No |
| Ver precio de compra y ganancia | Sí | No | No |
| Registrar ventas | Sí | Sí | No |
| Anular una venta | Sí | Solo con PIN del administrador | No |
| Registrar entrada de mercadería | Sí | No | Sí |
| Registrar mermas y ajustes de stock | Sí | No | Sí (el administrador lo ve en el historial) |
| Ver alertas de stock y vencimiento | Sí | Solo stock | Sí |
| Abrir y cerrar caja | Sí | Sí | No |
| Ver reportes de ventas y ganancias | Sí | Solo su propio cierre de caja | No |
| Gestionar usuarios y proveedores | Sí | No | No |
| Configuración y copias de seguridad | Sí | No | No |

## Requisitos funcionales

Cada requisito lleva un código (RF-xx) para poder referirse a él.

### Productos

- **RF-01** Registrar producto: nombre, código de barras, categoría, unidad (unidad, kg, litro, paquete), precio de compra, precio de venta, stock mínimo, proveedor (opcional) y foto (opcional).
- **RF-02** Buscar productos por nombre, código o categoría, y filtrar por "stock bajo" o "por vencer".
- **RF-03** Gestionar categorías (bebidas, abarrotes, limpieza, lácteos, etc.), editables por el administrador.
- **RF-04** Mostrar el margen de ganancia (S/ y %) calculado a partir de los precios de compra y venta; solo lo ve el administrador.
- **RF-05** Desactivar productos en lugar de borrarlos, para no perder el historial de ventas.
- **RF-06** Productos sin código de barras (pan, fruta a granel): se buscan por nombre o se les genera un código interno.

### Códigos de barras

- **RF-07** Escanear con la cámara del celular, sin internet, en estas pantallas: buscar producto, crear producto, vender y recibir mercadería.
- **RF-08** Si el código escaneado no existe, ofrecer crear el producto con ese código ya llenado.
- **RF-09** Aceptar también lectores de código de barras USB o Bluetooth (funcionan como teclado), útiles en la caja.

### Stock y vencimientos

- **RF-10** El stock se maneja por **lotes**: cada entrada de mercadería registra cantidad, fecha de vencimiento (opcional) y precio de compra.
- **RF-11** Al vender, el stock se descuenta automáticamente, primero del lote que vence antes.
- **RF-12** Registrar entradas de mercadería (con proveedor y fecha) y salidas que no son ventas: merma, vencido, roto, consumo interno, ajuste por conteo. Cada salida exige un motivo.
- **RF-13** Historial de movimientos por producto: quién, qué, cuánto y cuándo.

### Alertas

- **RF-14** Stock bajo: aviso cuando un producto llega a su stock mínimo o menos.
- **RF-15** Por vencer: aviso cuando un lote vence en los próximos N días (configurable, 7 por defecto) y cuando ya venció.
- **RF-16** Las alertas se ven en una pantalla propia, con un contador en el inicio, y como notificación del celular una vez al día.

### Ventas y caja

- **RF-17** Punto de venta: escanear o buscar productos, ajustar cantidades, ver el total y cobrar.
- **RF-18** Medios de pago: efectivo (con cálculo del vuelto), Yape/Plin y tarjeta. Solo se registra el medio; la app no procesa pagos.
- **RF-19** Avisar si se intenta vender más de lo que hay en stock, sin bloquear la venta (el stock del sistema puede estar desfasado).
- **RF-20** Apertura de caja con monto inicial y cierre con el resumen de lo vendido por medio de pago y la diferencia contra el efectivo contado.
- **RF-21** Anular una venta devuelve el stock y requiere el PIN del administrador.

### Reportes (solo administrador)

- **RF-22** Ventas del día, la semana y el mes: total, número de ventas y ganancia.
- **RF-23** Productos más vendidos y productos sin movimiento en los últimos 30 días.
- **RF-24** Valor del inventario a precio de compra y de venta.
- **RF-25** Ventas por cajero y por medio de pago.
- **RF-26** Exportar reportes y la lista de productos a Excel (CSV).

### Usuarios y proveedores

- **RF-27** El administrador crea, edita y desactiva usuarios y asigna su rol.
- **RF-28** Registro de proveedores: nombre, teléfono, productos que surte.
- **RF-29** Cierre de sesión automático tras un tiempo sin uso (configurable).

### Carga de datos

- **RF-30** Importar productos desde un archivo CSV (guardado desde Excel) con columnas: código, nombre, categoría, unidad, precio de compra, precio de venta, stock inicial, fecha de vencimiento y stock mínimo. Antes de confirmar, muestra los errores encontrados (códigos repetidos, precios vacíos). Solo el administrador.
- **RF-31** Datos de demostración: un comando del servidor carga categorías y unos 300 productos ficticios típicos de un minimarket peruano (abarrotes, bebidas, lácteos, limpieza, snacks), con precios en soles, algunos lotes por vencer y algunos con stock bajo. También crea tres usuarios de prueba: un administrador, un cajero y un reponedor.

## Arquitectura: red WiFi local sin internet

Un equipo central guarda la base de datos y los celulares se conectan a él por el WiFi de la tienda. El router no necesita contrato de internet: solo crea la red local.

```
[Celular de caja]          \
[Celular de reposición]  ----  [Router WiFi, sin internet]  ----  [Servidor central (PC): Dart + SQLite]
[Celular del admin]        /                                              |
                                                                 [Respaldo diario a USB]
```

- **Servidor central (una PC en la tienda).** Corre un servicio que guarda todos los datos y atiende a los celulares. Una PC es más estable que un celular como servidor, porque Android suele cerrar apps en segundo plano.
- **Celulares Android (clientes).** Muestran la app y consultan y envían datos al servidor.
- **Router WiFi.** Cualquier router doméstico. El servidor debe tener IP fija en la red (se configura en el router).
- **Conexión automática.** Los celulares encuentran al servidor solos en la red (descubrimiento por mDNS/NSD); si falla, se ingresa la IP a mano una sola vez.
- **Tolerancia a cortes de WiFi.** Cada celular guarda una copia local de los productos y precios. Si pierde la conexión, la caja puede seguir vendiendo: las ventas quedan en cola y se envían al servidor al reconectar.
- **Conflictos.** El servidor es la fuente de verdad. Las ventas nunca se descartan; si el stock queda negativo por ventas simultáneas, se genera una alerta para revisión.
- **Copias de seguridad.** El servidor hace una copia diaria automática en su disco y permite exportarla a un USB. Sin internet no hay respaldo en la nube, así que esto es importante.

Si en el futuro hay internet, se puede añadir respaldo en la nube sin cambiar la arquitectura.

## Modelo de datos

Estas son las tablas principales. El stock de un producto es la suma de sus lotes; no se guarda aparte, para que nunca se descuadre.

| Tabla | Campos principales | Notas |
| --- | --- | --- |
| usuarios | id, nombre, pin_hash, rol, activo | rol: ADMIN, CAJERO, REPONEDOR |
| categorias | id, nombre | |
| proveedores | id, nombre, telefono, notas | |
| productos | id, codigo_barras (único), nombre, categoria_id, unidad, precio_compra, precio_venta, stock_minimo, proveedor_id, foto, activo | precios en céntimos (enteros) para evitar errores de redondeo |
| lotes | id, producto_id, cantidad_inicial, cantidad_actual, fecha_vencimiento, precio_compra, fecha_ingreso | uno por cada entrada de mercadería |
| movimientos | id, producto_id, lote_id, tipo, cantidad, motivo, usuario_id, fecha | tipo: ENTRADA, VENTA, MERMA, AJUSTE, ANULACION |
| ventas | id, usuario_id, caja_id, fecha, total, medio_pago, monto_recibido, vuelto, estado | estado: COMPLETADA, ANULADA |
| detalle_venta | id, venta_id, producto_id, cantidad, precio_unitario, precio_compra_unitario | se guardan los precios del momento, para que la ganancia histórica no cambie |
| cajas | id, usuario_id, apertura, cierre, monto_inicial, efectivo_contado, diferencia | |
| configuracion | clave, valor | días de alerta de vencimiento, tiempo de cierre de sesión, nombre de la tienda |

Todas las tablas llevan un identificador único generado en el celular (UUID) y una fecha de última modificación, para que la sincronización tras un corte de WiFi no duplique registros.

## Pantallas y flujos

Al iniciar sesión, cada rol cae en la pantalla que más usa: el cajero en la venta, el reponedor en el inventario y el administrador en el inicio con el resumen del día.

| Pantalla | Quién la usa | Qué muestra |
| --- | --- | --- |
| Conexión al servidor | Todos (solo la primera vez) | Busca el servidor en la red o pide la IP |
| Inicio de sesión | Todos | Lista de usuarios y teclado para el PIN |
| Inicio | Administrador | Ventas y ganancia del día, contador de alertas, accesos rápidos |
| Venta | Cajero, administrador | Escáner, carrito, total, botón Cobrar |
| Cobro | Cajero, administrador | Medio de pago, monto recibido, vuelto |
| Caja | Cajero, administrador | Abrir caja, cerrar caja, resumen del turno |
| Productos | Todos (según permisos) | Lista con búsqueda, filtros y escaneo |
| Detalle de producto | Todos (según permisos) | Datos, lotes con vencimientos, historial |
| Crear o editar producto | Administrador, reponedor | Formulario con escaneo del código |
| Entrada de mercadería | Reponedor, administrador | Escanear, cantidad, vencimiento, proveedor |
| Merma o ajuste | Reponedor, administrador | Producto, cantidad, motivo |
| Alertas | Todos (según permisos) | Pestañas Stock bajo y Por vencer |
| Reportes | Administrador | Ventas, ganancias, más vendidos, exportar |
| Usuarios, proveedores, categorías | Administrador | Listas y formularios |
| Configuración | Administrador | Alertas, sesión, copias de seguridad |

**Flujo de venta (el más importante, debe ser rápido):**

1. El cajero escanea cada producto; se suma al carrito. Si escanea el mismo producto otra vez, sube la cantidad.
2. Puede cambiar cantidades o quitar productos del carrito.
3. Pulsa Cobrar, elige el medio de pago y, si es efectivo, escribe el monto recibido; la app muestra el vuelto.
4. Confirma: la venta se guarda, el stock baja y el carrito queda vacío para el siguiente cliente.

**Flujo de entrada de mercadería:**

1. El reponedor escanea el producto (si no existe, lo crea ahí mismo).
2. Ingresa cantidad, fecha de vencimiento y, opcionalmente, precio de compra y proveedor.
3. Confirma: se crea un lote nuevo y el stock sube.

## Requisitos no funcionales y stack técnico

Flutter para la app y Dart para el servidor: un solo lenguaje en todo el proyecto. Flutter ya está instalado en la PC de desarrollo, con un emulador Pixel 8.

| Parte | Tecnología | Por qué |
| --- | --- | --- |
| App Android | Flutter (Dart) | Ya instalado; un solo lenguaje con el servidor |
| Estado de la app | Riverpod | Ordenado y fácil de probar |
| Copia local en el celular | drift (SQLite) | Permite vender sin WiFi |
| Escáner | mobile_scanner | Usa la cámara y funciona sin internet |
| Comunicación | dio, JSON sobre HTTP en la red local | Sencillo y probado |
| Descubrimiento del servidor | bonsoir (mDNS) | Los celulares encuentran el servidor solos |
| Sincronización | connectivity_plus + cola local de ventas pendientes | Reenvía ventas al volver el WiFi |
| Notificaciones | flutter_local_notifications | Avisos diarios de alertas |
| Modelos compartidos | Paquete Dart /shared usado por app y servidor | Los mismos modelos en ambos lados |
| Servidor | Dart con shelf + shelf_router, en una PC con Windows o Linux | Mismo lenguaje que la app |
| Base de datos del servidor | SQLite (paquete sqlite3) | Cero configuración, suficiente para una tienda |
| Autenticación | PIN con hash (bcrypt) + token JWT | Rápido de usar en el mostrador |

**Requisitos no funcionales:**

- **Versión mínima:** Android 8.0 (API 26), para cubrir celulares económicos.
- **Velocidad:** escanear un producto y verlo en el carrito en menos de 1 segundo.
- **Capacidad:** al menos 5.000 productos y hasta 5 celulares conectados a la vez sin lentitud (2 en la demo).
- **Sin internet:** ninguna función depende de internet.
- **Seguridad:** los permisos se validan en el servidor, no solo en la app. Los PIN nunca se guardan en texto plano.
- **Idioma:** todo en español; montos en soles con formato S/ 0.00.
- **Usabilidad:** botones grandes y alto contraste en la pantalla de venta; modo claro y oscuro.
- **Datos:** copia de seguridad diaria automática; ninguna venta se pierde si se corta el WiFi o se apaga un celular.

## Alcance del MVP y fases

Construir por fases y probar cada una en la tienda antes de seguir. La fase 1 ya permite usar la app de verdad.

| Fase | Incluye | Requisitos |
| --- | --- | --- |
| 1. Base | Servidor en la red local, conexión de celulares, usuarios y roles con PIN, productos, categorías, escáner, stock por lotes, entradas de mercadería | RF-01 a RF-13 (salvo RF-09), RF-27, RF-30, RF-31 |
| 2. Ventas | Punto de venta, cobro, caja, anulaciones, ventas sin WiFi con sincronización | RF-17 a RF-21 |
| 3. Alertas y reportes | Stock bajo, vencimientos, notificaciones, reportes, exportar a CSV | RF-14 a RF-16, RF-22 a RF-26 |
| 4. Extras | Proveedores, copias de seguridad a USB, cierre de sesión automático, lector Bluetooth/USB | RF-09, RF-28, RF-29 |

**Fuera de alcance por ahora:** facturación electrónica SUNAT (boletas y facturas), impresión de tickets, cobro integrado con Yape/Plin o tarjeta, varias tiendas, respaldo en la nube.

**Decisiones tomadas:**

- **Servidor:** una PC con Windows o Linux.
- **Celulares:** 2 para la demo; el sistema soporta hasta 5.
- **Tickets y boletas:** fuera de alcance. Es un proyecto de clase y no emite comprobantes reales; el cierre de caja se ve en pantalla.
- **Catálogo grande:** los productos se cargan desde un CSV (RF-30), y para la demo hay datos de ejemplo (RF-31).
- **Alcance para la clase:** las fases 1 y 2 son el mínimo para una demo completa (inventario y ventas). La fase 3 (alertas y reportes) es la que más luce en la presentación. La fase 4 es opcional.
