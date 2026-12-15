# Cancionero & Setlist en LaTeX

Plantilla modular en **LuaLaTeX** para armar tanto un **setlist de concierto** como un **cancionero completo** con decenas o cientos de canciones, optimizado para leer en el teléfono, tablet o impreso en papel.

## Características principales

- **Una canción por página:** cada canción se compone en 1, 2 o 3+ columnas y se ajusta automáticamente si es larga para que nunca se corte entre páginas.
- **Índice multipágina automático con enlaces:** se actualiza en una sola compilación, fluye a tantas páginas como necesites, genera marcadores del PDF e incluye un botón sutil `↑ Índice` en cada canción para volver al inicio.
- **Setlist manual o Cancionero ordenado:**
  - `\OrdenIndice{manual}` respeta el orden exacto de tus `\input` y permite agrupar con `\categoria{...}`.
  - `\OrdenIndice{alfabetico}` ordena automáticamente en español (`Á`, `Ñ`, `¿...`).
  - `\OrdenIndice{artista}` agrupa y ordena automáticamente por artista y título.
- **Metadatos opcionales por canción:** `artista`, `tono`, `capo`, `afinacion`, `bpm`, `transponer`, `preferir`.
- **Transposición automática de acordes:** cambia el tono de cualquier canción (o de todo el cancionero) en semitonos sin reescribir acordes, preservando bajos (`Em7/B`), extensiones (`D9(11)`, `Em(add9)`) y anotaciones (`x4`, `N.C.`).
- **Presets modulares y temas:** `telefono`, `tablet`, `carta`, `a4`, `carta-horizontal`, `a4-horizontal`, además de temas `clasico`, `color` y `oscuro` (modo oscuro para escenario).
- **Fuentes open-source incluidas (`Inter` + `IBM Plex Mono`):** resultado idéntico en Overleaf, macOS, Windows y Linux sin instalar fuentes aparte.

---

## Uso rápido

### En Overleaf (sin instalar nada)
1. Descarga este repositorio como ZIP (o conéctalo desde GitHub) y súbelo a Overleaf.
2. En el menú superior izquierdo de Overleaf (**Menu → Compiler**), selecciona **LuaLaTeX**.
3. Compila `main.tex`.

### En macOS / Linux
```bash
chmod +x compilar.sh
./compilar.sh
```
*(Requiere TeX Live / MacTeX con `lualatex`, o puedes usar `latexmk main.tex`.)*

### En Windows
```powershell
powershell -ExecutionPolicy Bypass -File .\compilar.ps1
```
*(También puedes usar `lualatex main.tex`, `latexmk main.tex` o la extensión **LaTeX Workshop** en VS Code.)*

---

## Estructura del proyecto

```text
cancionero-latex/
├── main.tex               # Configuración principal y lista de canciones (\setlist)
├── configuracion.tex      # Motor LaTeX (presets, temas, columnas, índice)
├── cancionero.lua         # Motor Lua (ordenamiento en español y transposición)
├── fuentes/               # Fuentes SIL OFL (Inter + IBM Plex Mono)
├── plantillas/
│   └── nueva_cancion.tex  # Plantilla lista para copiar
├── ejemplos/              # Canciones de prueba para ver cada función
├── canciones/             # Pon aquí tus propias canciones .tex
├── compilar.sh            # Compilador rápido macOS / Linux
└── compilar.ps1           # Compilador rápido Windows
```

---

## Cómo agregar una canción

1. Copia `plantillas/nueva_cancion.tex` dentro de `canciones/` con un nombre sin espacios ni tildes (ej. `canciones/mi_cancion.tex`).
2. Edita el título, los metadatos opcionales, los acordes y la letra.
3. Añade `\input{canciones/mi_cancion}` dentro de `\setlist{ ... }` en `main.tex`.

```latex
\begin{cancion}[artista={Artista}, tono={D}, capo={2}, transponer={0}]{TÍTULO}
\seccion{VERSO 1:}
\acordes{[D - A/C# - Bm7 - G]}
Cada salto de línea del archivo es un verso nuevo
\nota{Rasgueo suave}

\separacion
\seccion{CORO:}
\acordes{[G - A - F#m7 - Bm7] x2}
Aquí va el coro

\nuevacolumna

\seccion{VERSO 2:}
\acordes{[D - A/C# - Bm7 - G]}
Segunda columna opcional (puedes omitir \nuevacolumna en canciones cortas)
\end{cancion}
```

### Comandos disponibles dentro de una canción

| Comando | Uso |
|---|---|
| `\seccion{VERSO 1:}` | Encabezado de sección |
| `\acordes{[F#m - C# - D/A] x2}` | Línea de acordes (acepta `#` directo y se transpone automáticamente) |
| `\nota{solo guitarra limpia}` | Indicación breve en cursiva |
| `\tablinea{e\|---0---2---3---\|}` | Línea de tablatura en fuente monoespaciada (conserva espacios exactos) |
| `\separacion` / `\separacion[6]` | Espacio vertical entre estrofas (en puntos) |
| `\nuevacolumna` (o `\columnasegunda`) | Divide la canción en 2, 3 o más columnas (opcional) |

---

## Personalización modular en `main.tex`

### Presets de página
```latex
\FormatoPagina{telefono}          % 100 x 210 mm vertical (por defecto)
\FormatoPagina{tablet}            % A5 vertical (148 x 210 mm)
\FormatoPagina{carta}             % Letter vertical (2 columnas en índice)
\FormatoPagina{a4}                % A4 vertical (2 columnas en índice)
\FormatoPagina{carta-horizontal}  % Letter horizontal (ideal para imprimir en 2 o 3 columnas)
\FormatoPagina{a4-horizontal}     % A4 horizontal
```

### Ajustes finos (sobrescriben el preset)
```latex
\ConfigurarPagina{ancho=100mm, alto=210mm, margen=6mm}
\ConfigurarTexto{tamano=10.5, interlineado=12.6, tamano-titulo=12.5, separacion-columnas=4mm}
\ConfigurarIndice{columnas=2, tamano=11.5, interlineado=15.5, espacio-item=5pt}
```

### Temas y colores
```latex
\Tema{clasico}  % Blanco y negro clásico (por defecto)
\Tema{color}    % Acordes en azul y secciones en gris pizarra
\Tema{oscuro}   % Fondo oscuro y acordes en ámbar (ideal para escenario / celular de noche)
```
También puedes personalizar cualquier color individual después de `\Tema{...}`:
```latex
\definecolor{CancioneroAcordes}{HTML}{B91C1C}
```

### Transposición automática
- **Por canción:** añade `transponer={+2}` o `transponer={-3}` en `\begin{cancion}[...]{...}`.
- **Global (todo el cancionero):** `\TransponerGlobal{-1}` en `main.tex` (se suma a la de cada canción).
- **Sostenidos vs. bemoles:** `preferir={auto}` (decide según la tonalidad), `preferir={sostenidos}` o `preferir={bemoles}`.

---

## Múltiples setlists sin duplicar canciones

Puedes crear distintos archivos en la raíz (por ejemplo `cancionero_completo.tex` y `setlist_ensayo.tex`) que compartan la misma carpeta `canciones/`: cada uno define su propio `\TituloCancionero`, `\OrdenIndice` y su bloque `\setlist{...}` con los `\input{canciones/...}` que necesites.

## Licencias

- Las fuentes incluidas en `fuentes/` (**Inter** y **IBM Plex Mono**) se distribuyen bajo la licencia libre **SIL Open Font License 1.1** (ver `fuentes/LICENSE-*.txt`).
