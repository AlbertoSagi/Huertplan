# Mapa del Proyecto: HuertPlan

Este documento resume la arquitectura, el alcance funcional y el estado actual del proyecto.

## 1. Stack tecnologico

- Framework: Flutter (Dart SDK `^3.11.1`)
- Backend: Supabase (PostgreSQL)
- Estado: Riverpod (`flutter_riverpod`)
- UI: Material 3 + `lucide_icons`
- Assets: imagenes locales de cultivos (`assets/images/cultivos/`)

## 2. Estructura principal

### `lib/`

- `main.dart`: arranque de app y Home (`MainDashboardScreen`).
- `core/supabase_client_config.dart`: inicializacion y cliente de Supabase.
- `models/`: entidades de dominio (`ubicacion`, `bancal`, `cultivo`, `ciclo`, `cosecha`).
- `screens/`: pantallas de detalle, formularios y flujos CRUD.
- `widgets/`: modulos reutilizables de Home y acciones rapidas.

### `lib/screens/`

- `nueva_ubicacion_screen.dart`: alta de huertos.
- `huerto_detalle_screen.dart`: detalle de huerto, edicion/eliminacion y gestion de bancales/ciclos.
- `bancal_detalle_screen.dart`: detalle de bancal y CRUD de ciclos + edicion/eliminacion de bancal.
- `cultivos_mes_screen.dart`: catalogo de cultivos.
- `cultivo_detail_screen.dart`: ficha tecnica del cultivo y alta de ciclo.
- `seleccionar_ciclo_screen.dart`: selector de ciclo para registrar cosecha.
- `registrar_cosecha_screen.dart`: CRUD de cosechas en un ciclo.

### `lib/widgets/`

- `carousel_cultivos.dart`: carrusel de "Cultivos del mes".
- `ubicaciones_dashboard.dart`: bloque "Mis huertos".
- `produccion_activa_panel.dart`: bloque "Produccion actual".
- `fab_cosecha.dart`: acceso rapido a registro de cosecha.

## 3. Modelo de datos (Supabase)

Tablas clave usadas por la app:

- `ubicaciones`
  - Identifica huertos/espacios.
  - Campos usados en UI: `nombre`, `latitud`, `longitud`, `zona_climatica` (enum).
- `bancales`
  - Subdivisiones de un huerto.
  - Campos usados: `nombre`, `ubicacion_id`, `ancho`, `largo`, `area`, `tipo_riego` (enum), `tipo_suelo` (enum), `estado`.
- `cultivos`
  - Catalogo agronomico.
  - Campos usados: `nombre`, `familia`, `riego`, `tipo`, `meses_siembra`, `meses_semillero`, `meses_cosecha`, `marco_planta_cm`, `marco_fila_cm`, `imagen_url`.
- `ciclos`
  - Relacion cultivo-bancal en el tiempo.
  - Campos usados: `bancal_id`, `cultivo_id`, `fecha_siembra`, `num_plantas`, `temporada` (enum), `estado`, `fecha_fin`.
- `cosechas`
  - Registros productivos por ciclo.
  - Campos usados: `ciclo_id`, `peso_kg`, `unidades`, `fecha_cosecha`.

## 4. Estado funcional (marzo 2026)

### Implementado

- Home con datos dinamicos de cultivos, huertos y produccion.
- CRUD de huertos.
- CRUD de bancales.
- CRUD de ciclos:
  - Alta desde ficha de cultivo y desde detalle de huerto/bancal.
  - Edicion y cierre manual.
  - Opcion de cierre con "cosecha final + cerrar".
  - Reapertura y borrado con reglas de seguridad.
- CRUD de cosechas:
  - Alta, edicion y borrado.
  - Registro vinculado a ciclo.
- Catalogo de cultivos con tarjetas compactas y busqueda.
- Ficha de cultivo con calendario de semillero, plantacion y cosecha.

### Reglas de negocio relevantes ya aplicadas

- Campos enum controlados por seleccion en UI (sin texto libre donde aplica).
- En cierre de ciclo:
  - Si hay cosechas previas, se toma la ultima como referencia.
  - Si no hay cosechas, cierre valido con 0 cosechas.
- Calculo de primera cosecha estimada en ciclos activos:
  - fecha siembra + meses de recoleccion del cultivo.

### Pendiente recomendado (siguiente fase)

- Consolidar pruebas de regresion visual y de datos en Home.
- Anadir tests de integracion para flujos criticos:
  - crear huerto,
  - crear bancal,
  - crear/cerrar ciclo,
  - registrar cosecha.
- Mejorar trazabilidad de errores en runtime (logs de Supabase + UI).

## 5. Convenciones activas

- Priorizar formularios guiados por enum cuando la columna lo sea en Supabase.
- Mantener orden de dimensiones como `largo` -> `ancho` en todos los formularios.
- Evitar campos en UI que no existan en base de datos (por ejemplo, descripcion en huerto si no esta en tabla).
