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

## Estructura unificada del repositorio

```text
moodtone/
├── index.html, styles.css, js/        # Web PWA (brusan.ar/moodtone/)
├── privacy/index.html                 # Política de privacidad (brusan.ar/moodtone/privacy/)
├── scripts/, tests/                   # Build esbuild + tests Node (paridad + CSP/PWA)
├── mobile/                            # App nativa Flutter Android + iOS (ar.brusan.moodtone)
│   ├── lib/                           # Motor cromático, puente Moodinfinite, cámara live y UI Arena & Silicio
│   ├── android/                       # Kotlin, Widget nativo AppWidget, firma release vía key.properties
│   ├── ios/                           # Swift/UIScene, PrivacyInfo.xcprivacy, Associated Domains
│   ├── test/                          # Unit tests, paridad JS↔Dart, smoke tests y capturas
│   └── scripts/setup-signing.sh       # Asistente local para generar keystore fuera de Git
├── store/                             # Kit de publicación Google Play + Apple App Store
│   ├── google-play/                   # Metadatos, Data Safety, Content Rating, íconos y capturas
│   ├── apple-app-store/               # Metadatos, App Privacy, Review Notes, ícono y capturas
│   ├── scripts/                       # Composición gráfica y validador (validate_store.py)
│   ├── PLAY_STORE_SIGNING_GUIDE.md
│   └── PUBLISH_CHECKLIST.md
└── .github/workflows/mobile-release.yml  # CI/CD: verificación Web+Flutter + builds Android (.aab/.apk) e iOS (.ipa)
```

## App móvil Flutter (Android + iOS)

- **Identificador:** `ar.brusan.moodtone` · **Versión:** `1.0.0+1` · **100% gratis**, sin anuncios ni tracking.
- **Capacidades clave:** paridad exacta con el motor de color web y puente Moodinfinite, contraste **WCAG 2.1 + APCA Lc**, simulador CVD, rampa tonal OKLCH, cámara live + extractor por foto con lupa, exportaciones nativas (PNG 1920×1080, SVG, `.ase`, `.moodtone.json`, tokens), y widget nativo de Android.
- **Firma local Android:** `mobile/android/key.properties` y keystores (`*.jks`, `*.keystore`, `*.p12`, `*.mobileprovision`) están excluidos de Git; usá `mobile/scripts/setup-signing.sh` si clonás el repo en un equipo nuevo.

### Comandos principales (`mobile/`)

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run

# Release Android (firmado si existe mobile/android/key.properties)
flutter build appbundle --release
flutter build apk --release

# Release iOS (requiere macOS + Xcode)
flutter build ios --release --no-codesign
```

## Kit de publicación y CI/CD

- Validar metadatos y capturas de tiendas: `python3 store/scripts/validate_store.py --require-screenshots`.
- El workflow [`.github/workflows/mobile-release.yml`](.github/workflows/mobile-release.yml) corre verificación web y Flutter en PRs que toquen `mobile/**`, y genera artefactos Android/iOS en tags `mobile-v*` o `workflow_dispatch` (ver lista de Secrets en la cabecera del YAML).
