# Sistema de Diseno: HuertPlan

Guia visual y de componentes para mantener consistencia en la app.

## 1. Direccion visual

- Concepto: "Agro-Tech" (natural + tecnico).
- Modo base: oscuro.
- Estilo: superficies limpias, bordes suaves, contraste alto y acentos verdes.

## 2. Paleta

| Uso | Color |
| --- | --- |
| Fondo principal | `#010C08` |
| Superficie/card | `#0A1F17` |
| Acento primario | `#00E676` |
| Texto principal | `#FFFFFF` |
| Texto secundario | `Colors.white54` |
| Estado critico | `#FF5252` |
| Estado advertencia | `#FF9800` |

## 3. Tipografia

- Familia actual: `Roboto` (tema global).
- Jerarquia recomendada:
  - Titulo seccion: `16-18`, `bold`
  - Titulo card: `14-16`, `bold`
  - Cuerpo: `12-14`, `regular/medium`
  - Meta/auxiliar: `9-11`

## 4. Geometria y espaciado

- Radios:
  - Cards principales: `16-24`
  - Botones/pills: `8-16`
- Bordes:
  - Preferencia por borde fino con blanco al 5-10% de opacidad.
- Elevacion:
  - Baja o nula; prioridad a contraste de superficie sobre sombras fuertes.
- Espaciado:
  - Vertical compacto en listados y cards informativas.

## 5. Componentes clave

### Cards de bancales

- Informacion minima visible:
  - nombre del bancal,
  - ocupacion (o libre),
  - area,
  - sistema de riego.
- Orden de listados:
  - de mas ocupado a menos ocupado.

### Ficha de cultivo

- Header con imagen y familia.
- Indicador de riego con gotas (1 baja, 2 media, 3 alta).
- Calendario anual por filas:
  - semillero,
  - plantar,
  - cosechar.
- Accion principal:
  - `Anadir Ciclo`.

### Formularios

- Campos enum en `Dropdown` (sin entrada libre).
- Orden de dimensiones:
  - `Largo` antes que `Ancho`.
- Mensajes de error y exito con `SnackBar` breve y claro.

## 6. Iconografia e imagenes

- Libreria: `lucide_icons`.
- Uso:
  - 24 px navegacion,
  - 16-20 px accion,
  - 12-14 px metadatos compactos.
- Imagenes de cultivos:
  - primero `imagen_url` si existe,
  - fallback a asset local por nombre normalizado.

## 7. Criterios UX aplicados

- Reducir ruido visual en cards de resumen.
- Mostrar detalle completo dentro de la pantalla de detalle, no en listados.
- Priorizar acciones de flujo completo (por ejemplo, seleccion de huerto + bancal al crear ciclo).

## 8. Notas de mantenimiento

- Mantener textos y documentacion en UTF-8.
- Evitar simbolos o caracteres que puedan romper assets/rutas (espacios, acentos o caracteres especiales en nombres de archivo).
