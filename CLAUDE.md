# Mino — reglas del proyecto

App Android de inventario y ventas para un minimarket peruano. Funciona en una red
WiFi local **sin internet**: un servidor en una PC y varios celulares como clientes.
La especificación completa está en [REQUISITOS.md](REQUISITOS.md); los requisitos se
citan por su código (RF-xx).

Es un proyecto de clase: debe funcionar de verdad en una demo con 2 celulares y una PC,
sin las exigencias de un sistema comercial. Preferir lo simple y claro.

## Fases

Se trabaja **una fase a la vez** y no se avanza sin que el usuario lo pida.

| Fase | Requisitos | Estado |
| --- | --- | --- |
| 1. Base | RF-01 a RF-13 (salvo RF-09), RF-27, RF-30, RF-31 | En curso |
| 2. Ventas | RF-17 a RF-21 (incluye drift y cola offline) | Pendiente |
| 3. Alertas y reportes | RF-14 a RF-16, RF-22 a RF-26 | Pendiente |
| 4. Extras | RF-09, RF-28, RF-29 | Pendiente |

## Estructura (monorepo, workspace de Dart)

```
pubspec.yaml   workspace que une los tres paquetes (un solo `dart pub get`)
shared/        paquete Dart puro: modelos, enums, permisos, dinero, contrato de la API
server/        Dart + shelf + shelf_router + SQLite (sqlite3)
  bin/servidor.dart   arranca el servidor HTTP y anuncia mDNS
  bin/demo.dart       carga datos de demostración (RF-31)
  lib/src/db, repositorios, servicios, rutas, middleware
  datos/              base de datos y fotos (NO va a git)
app/           Flutter (Android, mínimo API 26)
  lib/nucleo, funciones/<tema>, comun
```

- `shared` no puede depender de Flutter ni de `dart:io`: lo usan app y servidor.
- Las carpetas de primer nivel van en inglés (`server`, `app`, `shared`); todo lo demás en español.

## Stack

- App: Flutter, Riverpod 3 (estado), dio (HTTP), bonsoir (mDNS), mobile_scanner (cámara),
  shared_preferences, image_picker, file_picker. En esta versión de Flutter, Material se
  importa con `package:material_ui/material_ui.dart`.
- Servidor: Dart, shelf + shelf_router, sqlite3, bcrypt para PIN, JWT para sesiones.
- drift, connectivity_plus y flutter_local_notifications llegan en fases posteriores.

## Convenciones obligatorias

- **Todo en español**: nombres de clases, variables, funciones, tablas, columnas, rutas de
  la API, mensajes de error, textos de la app, comentarios y mensajes de commit.
  Excepción: palabras reservadas y APIs de librerías.
- **Dinero en céntimos (enteros `int`)**. Nunca `double` para montos. S/ 12.50 se guarda
  como `1250`. Se convierte a texto solo al mostrar, con `formatearSoles()` de `shared`
  (formato `S/ 0.00`).
- **Cantidades de stock en milésimas (enteros `int`)**, para todas las unidades por igual:
  5 unidades = `5000`, 0.250 kg = `250`. Así se puede vender fruta por peso sin `double`.
  Convertir solo al mostrar/leer con `formatearCantidad()` / `leerCantidad()` de `shared`.
- **IDs**: UUID v4 en texto, generados por quien crea el registro (el celular o el servidor).
  Nunca IDs autoincrementales.
- **Toda tabla** lleva `actualizado_en` (fecha ISO 8601 UTC) para la sincronización.
- **Fechas**: ISO 8601 en UTC en la API y la base de datos. Las fechas de vencimiento son
  solo fecha (`AAAA-MM-DD`).
- **Stock**: es la suma de `cantidad_actual` de los lotes. Nunca se guarda en `productos`.
  Las salidas descuentan primero del lote que vence antes (FEFO, RF-11).
- **No se borra**: productos y usuarios se desactivan (`activo = 0`) (RF-05, RF-27).
- **Cada cambio de stock** genera un `movimiento` con usuario, motivo y fecha (RF-13).
- **Permisos en el servidor**: la app oculta botones, pero el servidor siempre valida con
  la tabla de `shared/lib/src/permisos.dart` (fuente única).
- **PIN**: 4 a 6 dígitos, solo se guarda su hash bcrypt.
- El precio de compra y la ganancia solo se envían al rol ADMIN.

## Comandos

```bash
dart pub get                          # en la raíz: instala todo
cd server && dart run bin/demo.dart   # carga datos de demostración
cd server && dart run bin/servidor.dart
cd server && dart test                # pruebas del servidor
cd shared && dart test
cd app && flutter run                 # emulador o celular
cd app && flutter test
dart analyze                          # debe quedar sin errores (en app: flutter analyze)
```

Las pruebas de `app/test/cliente_api_test.dart` levantan un servidor real en memoria
(`mino_server` es dependencia de desarrollo de la app). En pruebas de widgets no hay red.

## Forma de trabajar

- El usuario es principiante: al terminar cada parte, explicar paso a paso cómo probarla
  en la PC, en el emulador y en el celular.
- Commit al terminar cada parte, con mensaje claro en español.
- Escribir pruebas para la lógica del servidor (permisos, lotes, CSV, endpoints).
