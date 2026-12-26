# Moodtone · Estudio de Paletas de Color

Web app progresiva (PWA) de [BRUSAN](https://brusan.ar/) para generar, afinar, validar y exportar paletas de color profesionales bajo el sistema visual **Arena & Silicio v1.2**, con compatibilidad bidireccional directa con **Moodinfinite**.

- **Producción:** [brusan.ar/moodtone/](https://brusan.ar/moodtone/)
- **Preview independiente:** `moodtone.pages.dev` (servida vía proxy en `brusan.ar/moodtone/`)
- **Motor base:** Port exacto del motor de color de `moodinfinite/modules/color-utils.js` y `moodtone-node.js`

## Características principales

- **9 modos de armonía** idénticos al elemento Moodtone del lienzo de Moodinfinite (`shades`, `tones`, `harmonies`, `complementary`, `split-complementary`, `triadic`, `tetradic`, `monochromatic`, `tints`).
- **Escenario cromático full-bleed**: bloqueo de tonos (`L`), fijación de color base, reordenamiento drag-and-drop / teclado (`Shift + ←/→`) con View Transitions, inserción de puntos medios OKLab y deshacer/rehacer (`Ctrl+Z / Ctrl+Y`).
- **Inspector de precisión**: deslizadores OKLCH (Lightness / Chroma), HSL (H/S/L), entrada HEX directa y escala tonal perceptual de 9 pasos.
- **Laboratorio de diseño**:
  1. **Contraste WCAG 2.2**: matriz completa `N × N` + `#121110` / `#F4F1EA` con filtro AA/AAA y prueba tipográfica en vivo.
  2. **Vista real**: póster editorial, componentes de interfaz con rotación de roles y gradiente perceptual OKLab.
  3. **Simulador de daltonismo (CVD)**: matrices Viénot (`Deuteranopía`, `Protanopía`, `Tritanopía`, `Acromatopsia`) con detección de colisiones perceptuales.
  4. **Extractor de imagen**: carga, arrastre o `Ctrl+V` de fotos con pins arrastrables sobre el canvas y modo *Equilibrada* o *Moodinfinite clásica*.
  5. **Código y exportación**: CSS `:root`, Tailwind v4 `@theme`, W3C Design Tokens JSON, SCSS, SVG vectorial, Adobe Swatch Exchange (`.ase`), PNG editorial (1920×1080) y tira PNG simple.
- **Biblioteca local y presets**: 8 paletas curadas + guardado local en `localStorage` + importación por pegado o archivo `.json`.

## Compatibilidad bidireccional con Moodinfinite

- **Copiar para pegar en canvas (`M`)**: genera el payload `type: "moodinfinite-items"` con `source: "moodtone-app"` y `placeAtViewportCenter: true` para pegar (`Ctrl+V`) directamente como nodo Moodtone interactivo centrado en la vista.
- **Copiar como tarjetas de color**: genera cajas `type: "box"` (`80×80 px`, `fromPalette: true`).
- **Envío en vivo / URL**: intenta entrega instantánea vía `BroadcastChannel("brusan-moodtone-bridge")` con `moodtone:ack`; si no hay pestaña abierta, abre Moodinfinite con `?importMoodtone=<base64url>&as=node`.
- **Archivo `.moodtone.json`**: descargable y arrastrable directo sobre un tablero activo de Moodinfinite.
- **Desde Moodinfinite**: el botón *Abrir en Moodtone Studio* envía el nodo activo a `#palette=<base64url>`.

## Build y desarrollo local

```bash
npm install
npm run build
npm run preview
```

Abrí `http://localhost:4174/`.

## Tests

```bash
npm test
```

`npm test` ejecuta `node --test "tests/*.test.mjs"` (paridad bit a bit con Moodinfinite, OKLCH, CVD, exportadores, bridge y validación de build PWA / CSP).

## Deploy en Cloudflare Pages

- **Build command:** `npm run build`
- **Build output directory:** `dist`
