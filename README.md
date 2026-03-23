# HuertPlan

App movil (Flutter + Supabase) para gestionar huertos, bancales, ciclos de cultivo y cosechas.

## Estado actual

- CRUD de huertos operativo (crear, editar, eliminar).
- CRUD de bancales operativo (crear dentro de huerto, editar, eliminar).
- Gestion de ciclos activa (alta, edicion, cierre, reapertura y borrado con validaciones).
- Registro de cosechas operativo (alta, edicion y borrado por ciclo).
- Catalogo y ficha de cultivos conectados a Supabase, con calendario y metricas agronomicas.
- Home con secciones principales: cultivos del mes, mis huertos y produccion actual.

## Stack

- Flutter (Dart, Material 3)
- Supabase (PostgreSQL + API)
- Riverpod
- Lucide Icons

## Arranque rapido

1. Instalar dependencias:
   - `flutter pub get`
2. Ejecutar la app:
   - `flutter run`

## Configuracion de backend

La conexion con Supabase se inicializa en:

- `lib/core/supabase_client_config.dart`

## Documentacion interna

- Mapa tecnico y estado funcional: [project_map.md](./project_map.md)
- Sistema visual y componentes UI: [design_system.md](./design_system.md)
