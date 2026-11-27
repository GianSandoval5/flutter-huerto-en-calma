<!-- mobile-factory:hero -->
<div align="center">

# 🌿 Huerto en Calma

### Observa antes de regar

[![CI](https://github.com/GianSandoval5/flutter-huerto-en-calma/actions/workflows/ci.yml/badge.svg)](https://github.com/GianSandoval5/flutter-huerto-en-calma/actions/workflows/ci.yml)
[![Flutter](https://img.shields.io/badge/Flutter-stable-02569B?logo=flutter)](https://flutter.dev)
[![MIT](https://img.shields.io/badge/licencia-MIT-214E3A.svg)](LICENSE)

[Problema](#qué-resuelve) · [Funciones](#funciones) · [Instalación](#instalación) · [MobileLab](#mobilelab-y-sqlite) · [Pruebas](#calidad-y-pruebas) · [Arquitectura](#arquitectura)

</div>

Huerto en Calma organiza plantas, rutinas flexibles y observaciones. Su diferencia principal: una rutina de riego no significa “regar ahora”; primero pide comprobar la humedad. Si el sustrato continúa húmedo, registra la decisión de esperar sin adelantar el próximo cuidado.

> Los datos incluidos son sintéticos. La aplicación no diagnostica plantas ni reemplaza indicaciones específicas de especie, clima, sustrato o un profesional.

## Qué resuelve

Los calendarios rígidos pueden convertir un recordatorio útil en una acción automática. Fuentes hortícolas recomiendan revisar la humedad y regar cuando la planta realmente lo necesita. Esta app separa **revisar**, **realizar** y **omitir con motivo**.

## Funciones

| Pantalla | Flujo |
|---|---|
| Plantas | Carga, error/reintento, vacío, alta y cuidados pendientes. |
| Editor de planta | Nombre, ubicación/luz y fecha con validaciones. |
| Detalle | Rutinas activas, estado, historial y eliminación confirmada. |
| Editor de rutina | Riego, nutrición, poda o rotación; intervalo y control de humedad. |
| Sesión de cuidado | Selección, humedad, nota, realización u omisión razonada. |

La interfaz ofrece desplazamiento, diseño adaptable, controles etiquetados, estados de carga y mensajes recuperables. No se incluyen capturas simuladas; la pieza de LinkedIn es una ilustración promocional.

## Stack verificado

| Componente | Contrato |
|---|---|
| Flutter/Dart | canal estable, Dart `>=3.13.0 <4.0.0` |
| material_ui | `1.11.1` |
| http | `^1.6.0` |
| MobileLab | `1.1.0`, Data API y SQLite local |

Las versiones exactas resueltas quedan en `pubspec.lock` y la evidencia del publicador.

## Instalación

Necesitas Flutter estable con Android SDK, Python 3, Git y MobileLab 1.1.0.

```bash
git clone https://github.com/GianSandoval5/flutter-huerto-en-calma.git
cd flutter-huerto-en-calma
flutter pub get
```

Descarga MobileLab desde sus [releases oficiales](https://github.com/GianSandoval5/MobileLab/releases/tag/v1.1.0). Para Linux x64 verifica el SHA-256:

```text
263305e2a0168d01af3334b5a62029e85bf0b319c20d343b35f4b3573459f953
```

Inicia el proveedor local y mantenlo en ejecución:

```bash
mobilelab start
```

En otra terminal:

```bash
flutter run
```

## MobileLab y SQLite

[`mobilelab.yaml`](mobilelab.yaml) configura el proceso y [`mobilelab/data.yaml`](mobilelab/data.yaml) declara únicamente `/api/plants`. `mobilelab/seeds/plants.json` contiene ejemplos ficticios.

| Operación | Endpoint |
|---|---|
| Listar | `GET /api/plants` |
| Crear/reemplazar | `PUT /api/plants/{id}` |
| Eliminar | `DELETE /api/plants/{id}` |

MobileLab es un **sandbox local de desarrollo y CI**, no un backend alojado. No necesita cuentas, Docker ni SDK para CRUD, pero su proceso debe permanecer activo. Flutter usa HTTP normal; los SDK de eventos no son clientes de base de datos. SQLite conserva plantas, rutinas y observaciones después de reiniciar.

### URL por plataforma

| Entorno | URL |
|---|---|
| Android Emulator | `http://10.0.2.2:4566` |
| iOS Simulator / escritorio | `http://127.0.0.1:4566` |
| Android físico por USB | `adb reverse tcp:4566 tcp:4566` y loopback |
| Dispositivo por LAN | `http://IP_DEL_EQUIPO:4566`, con host/firewall restringidos |

```bash
flutter run --dart-define=MOBILELAB_URL=http://127.0.0.1:4566
```

Nunca confirmes `*.db`, `*.db-*`, `.state.json`, claves o datos reales.

## Calidad y pruebas

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test --coverage
flutter build apk --debug
python3 scripts/verify_mobilelab.py
```

Las pruebas aisladas cubren vencimientos, riego omitido por humedad, snapshots, DTO, HTTP simulado, errores, desconexión, timeout, estado y flujos de widgets. El contrato local usa `auth.enabled: false`; no se inventaron pruebas de credenciales.

`verify_mobilelab.py` crea un directorio temporal y puerto libre, escribe una planta con rutina/observación, reinicia MobileLab, verifica la persistencia SQLite y elimina solo el documento de integración. GitHub Actions repite formato, análisis, cobertura, auditoría, licencias, Gitleaks, integración real y APK Android debug.

## Arquitectura

```text
lib/features/garden/
├── domain/        # Plant, reglas y PlantRepository
├── data/          # DTO y adaptador HTTP inyectable
└── presentation/  # GardenStore y cinco pantallas
```

`main.dart` resuelve la URL e inyecta el repositorio. La presentación no conoce HTTP y las pruebas usan memoria o un cliente simulado. Consulta la [guía de integración remota](docs/integracion-remota.md).

## Límites y hoja de ruta

- Los intervalos son recordatorios definidos por el usuario, no recetas por especie.
- No hay sensores, identificación por fotografía, pronóstico, notificaciones ni diagnóstico.
- MobileLab requiere proceso local y no sirve como backend de producción.
- Próximos pasos: filtros por ubicación, exportación accesible y un adaptador remoto con identidad/control de conflictos.

El [registro de ideas](docs/registro.md) documenta deduplicación y fuentes.

## Autor, comunidad y licencia

**Gian Sandoval — Arquitecto Mobile.** Si Huerto en Calma te resulta útil, déjale una ⭐.

[GitHub](https://github.com/GianSandoval5) · [LinkedIn](https://www.linkedin.com/in/giansandoval/) · [Web](https://giansandoval.com)

El código original usa [licencia MIT](LICENSE). Las dependencias conservan sus licencias en [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Consulta [CONTRIBUTING.md](CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) y [SECURITY.md](SECURITY.md).


## Conecta con Gian Sandoval

Si este proyecto te sirve, deja una ⭐ en el repositorio para apoyar la serie de proyectos abiertos.

- GitHub: https://github.com/GianSandoval5
- LinkedIn: https://www.linkedin.com/in/giansandoval/
- Web: https://giansandoval.com

**Gian Sandoval — Arquitecto Mobile**
