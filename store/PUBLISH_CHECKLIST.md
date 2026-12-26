# Checklist de publicación — Moodtone v1.0.0 (`ar.brusan.moodtone`)

Cuenta Google Play Console: **`info.brusan@gmail.com`**
Correo de soporte y privacidad: **`info.brusan@gmail.com`**
Web: `https://brusan.ar/moodtone/` · Privacidad: `https://brusan.ar/moodtone/privacy/`
Workflow CI/CD: `.github/workflows/mobile-release.yml`

---

## Fase 0 · Verificaciones previas al lanzamiento

- [ ] Confirmar que `https://brusan.ar/moodtone/privacy/` responda `200 OK` públicamente (sin inline scripts ni errores de CSP).
- [ ] Confirmar que `https://brusan.ar/.well-known/assetlinks.json` responda `200 OK` con `Content-Type: application/json`.
- [ ] Confirmar respaldo externo de `/home/antigravity/moodtone-signing/moodtone-upload.jks` y credenciales en gestor de contraseñas (ver [`PLAY_STORE_SIGNING_GUIDE.md`](PLAY_STORE_SIGNING_GUIDE.md)).
- [ ] Cargar secretos de Android en GitHub Actions (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`).
- [ ] Ejecutar validación local de metadatos, iconos y capturas:
  ```bash
  python3 store/scripts/validate_store.py
  ```
- [ ] Publicar el tag de versión para compilar el artefacto release desde CI (o generar localmente con `flutter build appbundle --release`):
  ```bash
  git tag mobile-v1.0.0
  git push origin mobile-v1.0.0
  ```
- [ ] Descargar `moodtone-release.aab` desde los artefactos del workflow `.github/workflows/mobile-release.yml` (o desde `mobile/build/app/outputs/bundle/release/app-release.aab`).

---

## Fase 1 · Google Play Console (`info.brusan@gmail.com`)

### 1.1 Crear la aplicación
- [ ] Ingresar a Play Console con `info.brusan@gmail.com` → **Crear app**.
- [ ] Nombre de la app: `Moodtone — Estudio de Color` (idioma predeterminado: **Español (Latinoamérica) — es-419**).
- [ ] Tipo: **App** · Precio: **Gratis**.
- [ ] Aceptar las declaraciones del Programa para Desarrolladores y las leyes de exportación de EE. UU.

### 1.2 Ficha de Play Store (copiar desde `store/google-play/`)
- [ ] Idioma **es-419** (`store/google-play/metadata/es-419/`):
  - Título (`title.txt`, ≤30)
  - Descripción breve (`short_description.txt`, ≤80)
  - Descripción completa (`full_description.txt`, ≤4000)
- [ ] Agregar traducción **Inglés (Estados Unidos) — en-US** (`store/google-play/metadata/en-US/`):
  - Título, descripción breve y descripción completa.
- [ ] **Gráficos**:
  - Ícono de la app: `store/google-play/assets/icon-512x512.png` (512×512 PNG RGB)
  - Gráfico de funciones: `store/google-play/assets/feature-graphic-1024x500.png` (1024×500 PNG RGB)
  - Capturas de teléfono (6 por idioma): `store/google-play/screenshots/{es-419,en-US}/phone/01.png..06.png` (1080×1920)
  - Capturas de tablet de 10" (2 por idioma): `store/google-play/screenshots/{es-419,en-US}/tablet/01.png..02.png` (1920×1200)
- [ ] **Configuración de la ficha**:
  - Categoría: **Arte y diseño** (*Art & Design*)
  - Etiquetas sugeridas: *Diseño gráfico*, *Color*, *Herramientas de diseño*
  - Correo electrónico de contacto: `info.brusan@gmail.com`
  - Sitio web: `https://brusan.ar/moodtone/`
  - Política de privacidad: `https://brusan.ar/moodtone/privacy/`

### 1.3 Contenido de la app (formularios obligatorios)
- [ ] **Política de privacidad**: `https://brusan.ar/moodtone/privacy/`
- [ ] **Acceso a la app**: Toda la funcionalidad disponible sin restricciones especiales (sin login).
- [ ] **Anuncios**: No contiene anuncios.
- [ ] **Clasificación de contenido (IARC)**: completar según [`google-play/CONTENT_RATING_ANSWERS.md`](google-play/CONTENT_RATING_ANSWERS.md) → resultado esperado **Todos / PEGI 3 / Everyone**.
- [ ] **Público objetivo y contenido**: 13+ / 18+ (herramienta profesional de diseño, sin atractivo infantil específico).
- [ ] **Apps de noticias / COVID / Gobierno / Finanzas / Salud**: No.
- [ ] **Seguridad de los datos (Data Safety)**: completar según [`google-play/DATA_SAFETY_ANSWERS.md`](google-play/DATA_SAFETY_ANSWERS.md) → **No recopila ni comparte datos**.
- [ ] **ID de publicidad**: No.

### 1.4 Pista de pruebas internas (Internal Testing)
- [ ] Ir a **Pruebas → Pruebas internas → Crear nueva versión**.
- [ ] Activar **Play App Signing** (clave administrada por Google) y subir `app-release.aab` (`versionCode 1`, `1.0.0`).
- [ ] Notas de la versión (`changelogs/1.txt` en `es-419` y `en-US`).
- [ ] Agregar tu propio correo y un grupo chico de testers → publicar en Pruebas internas.
- [ ] Instalar desde el enlace oficial de Play Store y probar en un teléfono físico:
  - [ ] Cuentagotas de cámara en vivo + captura de foto + pins con lupa.
  - [ ] Exportación PNG, SVG, `.ase`, Tailwind v4, W3C JSON y puente a Moodinfinite.
  - [ ] Widget de pantalla de inicio (tocar un swatch y verificar que copie el HEX).
  - [ ] Share Target: compartir una imagen desde Galería hacia Moodtone.
- [ ] **Paso clave post-primera subida**: copiar el **SHA-256 de la clave de firma de la app** en Play Console → *Firma de la app de Google Play* y agregarlo en `brusan-web/public/.well-known/assetlinks.json` (ver [`PLAY_STORE_SIGNING_GUIDE.md`](PLAY_STORE_SIGNING_GUIDE.md)). Desplegar `brusan-web`.

### 1.5 Pista de pruebas cerradas (requisito para cuentas personales nuevas)
> [!IMPORTANT]
> Si la cuenta personal `info.brusan@gmail.com` fue creada después del **13 de noviembre de 2023**, Google Play exige completar **al menos 12 testers suscriptos de forma continua durante 14 días consecutivos** en **Pruebas cerradas** antes de habilitar el botón *Solicitar acceso a producción*.
> *(Si tu cuenta ya es anterior o ya cumplió el requisito / es organización, podés pasar directo al paso 1.6.)*

- [ ] Ir a **Pruebas → Pruebas cerradas → Crear pista (Alpha)** y promover el `.aab` aprobado en Pruebas internas.
- [ ] Sumar mínimo **12 correos de Gmail reales** (recomendado 14–16 para tener margen por si alguien desinstala).
- [ ] Compartir el enlace de inscripción y pedir que abran la app y dejen feedback real durante los 14 días.
- [ ] Al día 14, responder las preguntas del formulario **Solicitar acceso a producción** (cómo se reclutaron los testers, feedback recibido y ajustes hechos).

### 1.6 Lanzamiento a Producción
- [ ] Ir a **Producción → Crear nueva versión** (o promover el `.aab` desde pruebas).
- [ ] Seleccionar países/regiones (recomendado: todos los países).
- [ ] Iniciar **lanzamiento escalonado** (ej. 20% → 50% → 100%) o lanzamiento directo al 100% una vez verificado en pruebas cerradas.
- [ ] Confirmar en **Panel → Resumen de publicación** que no queden advertencias bloqueantes y enviar a revisión.
- [ ] Tras la aprobación, verificar la ficha pública `https://play.google.com/store/apps/details?id=ar.brusan.moodtone` y actualizar el enlace en `brusan.ar/moodtone/`.

---

## Fase 2 · Apple App Store Connect / TestFlight

> Requiere cuenta **Apple Developer Program** (USD 99/año) y certificados cargados en GitHub Secrets (`IOS_CERTIFICATE_BASE64`, `IOS_CERTIFICATE_PASSWORD`, `IOS_PROVISIONING_PROFILE_BASE64`, `APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_API_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY_BASE64`).

### 2.1 Preparación en Apple Developer Portal y `brusan-web`
- [ ] Registrar el App ID explícito `ar.brusan.moodtone` con la capacidad **Associated Domains** habilitada.
- [ ] Reemplazar `TEAMID_PLACEHOLDER` en `brusan-web/public/.well-known/apple-app-site-association` por tu **Team ID** real de 10 caracteres y desplegar `brusan-web`.
- [ ] Crear certificado **Apple Distribution** y perfil de aprovisionamiento **App Store** para `ar.brusan.moodtone`.
- [ ] Generar una **App Store Connect API Key** (rol *App Manager*) y cargar los secretos en GitHub Actions.

### 2.2 Crear la app en App Store Connect
- [ ] Nueva app → Plataforma **iOS**, Nombre `Moodtone — Estudio de Color`, Idioma principal **Español (México) — es-MX** (o Inglés en-US), Bundle ID `ar.brusan.moodtone`, SKU `ar.brusan.moodtone`.
- [ ] Precio y disponibilidad: **Gratis ($0.00)** en todos los países.

### 2.3 Build y TestFlight vía CI
- [ ] Ejecutar el workflow `.github/workflows/mobile-release.yml` manualmente (`workflow_dispatch` con `upload_testflight: true`) o empujar un tag `mobile-v1.0.0`.
- [ ] Verificar que el `.ipa` contenga `PrivacyInfo.xcprivacy` y el ícono `1024×1024` sin canal alfa.
- [ ] En App Store Connect → **TestFlight**, confirmar procesamiento sin advertencias (`ITSAppUsesNonExemptEncryption = false` evita el cuestionario de cifrado).
- [ ] Probar en iPhone y iPad físicos (cámara en vivo, foto de muestra, lupa, exportación PNG/SVG/`.ase`, apertura de `.moodtone.json`, doble panel en iPad).

### 2.4 Metadatos, capturas y revisión
- [ ] Cargar textos de `store/apple-app-store/metadata/es-MX/` y `store/apple-app-store/metadata/en-US/`:
  - Nombre, Subtítulo, Texto promocional, Descripción, Keywords (sin espacios tras comas) y Novedades.
- [ ] Subir capturas RGB sin canal alfa:
  - **iPhone 6.9"** (`1320×2868`): `store/apple-app-store/screenshots/{es-MX,en-US}/iphone-6.9/01.png..06.png`
  - **iPhone 6.7"** (`1290×2796`): `store/apple-app-store/screenshots/{es-MX,en-US}/iphone-6.7/01.png..06.png`
  - **iPad 13"** (`2048×2732`): `store/apple-app-store/screenshots/{es-MX,en-US}/ipad-13/01.png..02.png`
- [ ] **App Privacy**: responder según [`apple-app-store/APP_PRIVACY_ANSWERS.md`](apple-app-store/APP_PRIVACY_ANSWERS.md) → etiqueta **Datos no recopilados**.
- [ ] **Edad**: **4+**.
- [ ] **App Review Information**: desmarcar *Sign-in required*, contacto `info.brusan@gmail.com` y pegar las notas de [`apple-app-store/APP_REVIEW_NOTES.md`](apple-app-store/APP_REVIEW_NOTES.md).
- [ ] **Enviar para revisión** (*Add for Review → Submit to App Review*).

---

## Fase 3 · Post-lanzamiento

- [ ] Probar enlaces `https://brusan.ar/moodtone/` y `moodtone://` en Android e iOS reales.
- [ ] Confirmar respuesta de `info.brusan@gmail.com` ante cualquier consulta de usuarios o reseña.
- [ ] Para futuras versiones (ej. `1.0.1+2`): incrementar `version` en `mobile/pubspec.yaml`, agregar `changelogs/2.txt` en `store/google-play/metadata/{es-419,en-US}/`, actualizar `release_notes.txt` y etiquetar `mobile-v1.0.1`.
