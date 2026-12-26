# Google Play — Respuestas del formulario Seguridad de los datos (Data Safety)

App: **Moodtone** (`ar.brusan.moodtone`) · Versión `1.0.0` (`versionCode 1`)
Editor: **BRUSAN — David Brum** · Contacto: `info.brusan@gmail.com`
Política de privacidad: `https://brusan.ar/moodtone/privacy/`

---

## Resumen general

Moodtone es una herramienta 100% offline, sin cuentas, sin publicidad, sin compras integradas y sin SDKs de analítica ni seguimiento. **No recopila ni comparte ningún dato del usuario.**

---

## Paso 1: Recopilación y seguridad de los datos

| Pregunta en Play Console | Respuesta | Justificación |
| :--- | :--- | :--- |
| ¿Tu app recopila o comparte alguno de los tipos de datos de usuario requeridos? | **No** | No hay servidores, SDKs de analytics, SDKs de publicidad ni telemetría. |
| *(Las preguntas sobre cifrado en tránsito y eliminación de datos solo aparecen si respondés "Sí". Si Play Console las muestra igual en alguna revisión:)* | | |
| ¿Todos los datos recopilados se cifran en tránsito? | No aplica (0 datos recopilados) | Los únicos enlaces salientes (`brusan.ar/moodinfinite/`, `brusan.ar/moodtone/privacy/`) usan HTTPS y se abren solo por acción explícita del usuario. |
| ¿Proporcionás una forma para que los usuarios soliciten la eliminación de datos? | No aplica (0 datos recopilados) | Todos los datos viven localmente en el dispositivo (`SharedPreferences` y caché local); se eliminan al borrar los datos de la app o desinstalarla. |

---

## Paso 2: Tratamiento efímero (por qué Cámara y Fotos = "No recopilado")

Si Play Console pregunta internamente o en revisión manual por los permisos `CAMERA` o recepción de imágenes vía `ACTION_SEND` (`image/*`):

- **Cámara (`CAMERA`)**: se usa exclusivamente en memoria del dispositivo para muestrear colores en tiempo real (cuentagotas en vivo) y capturar una foto opcional para extraer su paleta con pins y lupa. Los fotogramas se procesan **de manera efímera en el dispositivo** y nunca se transmiten ni se almacenan en servidores externos.
- **Imágenes compartidas o seleccionadas (`ACTION_SEND` / selector de galería)**: se leen en caché local temporal únicamente para extraer los códigos de color. No se suben a la nube ni se comparten con terceros.
- **Archivos exportados (PNG, SVG, `.ase`, CSS, Tailwind v4, W3C JSON, SCSS, Flutter, `.moodtone.json`)**: se generan localmente y se entregan solo cuando el usuario pulsa Exportar/Compartir.
- **Almacenamiento local (`SharedPreferences` + Widget de inicio)**: guarda las paletas creadas por el usuario y preferencias (idioma, formato de lectura, vibración háptica) exclusivamente en el dispositivo.
- **Puente Moodinfinite (opcional)**: cuando el usuario toca explícitamente abrir o enviar a `https://brusan.ar/moodinfinite/`, el navegador externo abre la URL con los códigos de color codificados en el parámetro de la paleta; no se adjunta ningún identificador personal ni de dispositivo.

---

## Paso 3: Verificación de permisos en `AndroidManifest.xml`

Antes de enviar el formulario, confirmá en *Paquete de la app* de Play Console que solo figuren permisos mínimos coherentes con esta declaración:

- `android.permission.CAMERA` (opcional; hardware declarado con `required="false"` para compatibilidad con tablets/Chromebooks sin cámara)
- `android.permission.VIBRATE` (feedback háptico al muestrear/copiar)
- Sin permisos de ubicación, contactos, micrófono, teléfono, `AD_ID` ni almacenamiento amplio.

---

## Paso 4: Otras declaraciones relacionadas en Play Console

- **Anuncios (Ads)**: **No**, la app no contiene anuncios.
- **Acceso a la app (App access)**: **Toda la funcionalidad está disponible sin restricciones especiales** (no requiere inicio de sesión, cuentas ni códigos de prueba).
- **Apps de noticias / COVID / Gobierno / Finanzas / Salud**: **No** aplica ninguna.
- **ID de publicidad (Advertising ID)**: **No**, la app no usa ID de publicidad.
