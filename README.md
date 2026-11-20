# Mino

App Android de inventario para el minimarket Mino. Funciona en la red WiFi de la
tienda, sin internet: un **servidor** en la PC guarda los datos y los **celulares**
se conectan a él. Ver [REQUISITOS.md](REQUISITOS.md).

```
shared/   modelos y reglas comunes (Dart)
server/   servidor: API + base de datos SQLite      → ver server/README.md
app/      app Android (Flutter)
```

Estado: **Fase 1** (usuarios y roles con PIN, productos, categorías, escáner,
stock por lotes, entradas, mermas y ajustes, importación CSV, datos de demo).

## Puesta en marcha rápida

```bash
dart pub get                       # una vez, en esta carpeta
cd server
dart run bin/demo.dart             # una vez: carga productos y usuarios de prueba
dart run bin/servidor.dart         # deja esta terminal abierta
```

En otra terminal:

```bash
cd app
flutter run                        # con el emulador abierto o el celular conectado
```

Usuarios de prueba: **Administrador 1234**, **Carla Cajera 1111**, **Rubén Reponedor 2222**.

## Probar en el emulador

1. Abre el emulador: `flutter emulators --launch Pixel_8` (o desde Android Studio → Device Manager).
2. Con el servidor encendido, ejecuta `flutter run` dentro de `app`.
3. En la pantalla "Conectar con el servidor", escribe **10.0.2.2** y pulsa Conectar.
   (El emulador no encuentra el servidor solo: `10.0.2.2` es "la PC" vista desde el emulador.)
4. El emulador no tiene cámara real: en el escáner, escribe el código en el campo de abajo.

## Probar en un celular Android

1. En el celular: **Ajustes → Acerca del teléfono** → toca 7 veces "Número de compilación".
   Luego **Ajustes → Opciones de desarrollador** → activa **Depuración USB**.
2. Conecta el celular por USB y acepta el aviso "¿Permitir depuración USB?".
3. `flutter devices` debe mostrarlo. Luego `flutter run` dentro de `app`.
4. El celular debe estar en el **mismo WiFi** que la PC. La app busca el servidor sola;
   si no lo encuentra, escribe la IP que muestra el servidor al arrancar (ej. 192.168.1.45).

Para instalar sin cable: `flutter build apk --release` y pasa el archivo
`app/build/app/outputs/flutter-apk/app-release.apk` al celular.

## Si el celular no se conecta

- **Firewall de Windows**: la primera vez que arranca el servidor, Windows pregunta si
  permite a Dart usar la red: marca **Redes privadas** y **Permitir**. Si lo cerraste,
  ve a *Firewall de Windows Defender → Permitir una aplicación* y activa "dart".
- **Red pública**: en *Configuración → Red e Internet → WiFi*, marca la red como **Privada**.
- **VPN** (Radmin, Hamachi...): puede confundir la búsqueda automática; escribe la IP a mano.
- Prueba en el navegador del celular: `http://IP-DE-LA-PC:8080/api/salud` debe mostrar `{"app":"mino"...}`.

## Pruebas automáticas

```bash
cd shared && dart test
cd server && dart test
cd app && flutter test
```
