# Guía de firma de Android y Play App Signing — Moodtone

App: **Moodtone** (`ar.brusan.moodtone`) · Versión `1.0.0` (`versionCode 1`)
Cuenta Play Console: `info.brusan@gmail.com`

> [!CAUTION]
> **Nunca** subas el archivo `.jks`, `key.properties` ni sus contraseñas al repositorio Git, chats, correos sin cifrar o carpetas públicas. Mantené siempre las contraseñas en tu gestor de contraseñas personal.

---

## 1. Datos del keystore de subida (Upload Key)

El keystore de subida ya está generado fuera del repositorio:

| Campo | Valor |
| :--- | :--- |
| Ruta local | `/home/antigravity/moodtone-signing/moodtone-upload.jks` |
| Alias | `moodtone-upload` |
| Archivo de configuración Gradle | `mobile/android/key.properties` *(gitignorado)* |
| **SHA-1** | `E4:AC:1F:67:41:20:92:9E:62:68:6F:2D:C1:94:B2:F1:DE:DE:9F:F4` |
| **SHA-256** | `CB:A6:2D:7E:EB:13:82:C2:58:4B:AC:45:30:66:FD:CD:C9:1C:EC:2B:81:15:A6:D9:EC:17:C1:57:BE:A9:4B:46` |

Para verificar estas huellas en cualquier momento (te pedirá la contraseña localmente sin escribirla en pantalla):

```bash
keytool -list -v -keystore /home/antigravity/moodtone-signing/moodtone-upload.jks -alias moodtone-upload
```

---

## 2. Checklist de respaldo obligatorio (antes de subir a Play Console)

Si perdés el upload keystore no perdés la app (gracias a Play App Signing se puede restablecer), pero resguardar dos copias te ahorra días de espera:

- [ ] Copiá `/home/antigravity/moodtone-signing/moodtone-upload.jks` a un almacenamiento cifrado externo (ej. unidad USB cifrada o bóveda de archivos de tu gestor de contraseñas).
- [ ] Guardá una segunda copia en un lugar independiente (ej. Google Drive privado en una carpeta cifrada o disco de backup offline).
- [ ] Guardá en tu gestor de contraseñas: **alias** (`moodtone-upload`), **contraseña del keystore** y **contraseña de la clave**.
- [ ] Verificá con `git status` en `davidbrum25/moodtone` que ni `*.jks` ni `key.properties` aparezcan como archivos rastreados o sin rastrear.

---

## 3. Configuración de Play App Signing en Google Play Console

1. Entrá a Google Play Console con `info.brusan@gmail.com`.
2. Al crear la app **Moodtone** (`ar.brusan.moodtone`) y subir el primer **Android App Bundle (`.aab`)** en *Pruebas internas*, Play Console activa **Play App Signing** por defecto.
3. Elegí la opción recomendada: **Dejar que Google administre y proteja la clave de firma de la app**.
   - El keystore `moodtone-upload.jks` funciona únicamente como **clave de subida** (upload key).
   - Google vuelve a firmar el `.aab` final con la **clave de firma de la app** (app signing key) antes de entregarlo a los dispositivos.
4. Una vez procesada la primera subida, andá a:
   **Configuración → Integridad de la app → Firma de la app de Google Play** (*Setup → App integrity → App signing*).
5. Copiá el certificado **SHA-256 de la clave de firma de la app** *(no confundir con la clave de subida)*.

---

## 4. Actualizar `assetlinks.json` para App Links verificados (`https://brusan.ar/moodtone/*`)

Después del primer upload a Play Console, Android verifica `https://brusan.ar/.well-known/assetlinks.json` usando el **SHA-256 de la clave de firma de la app** de Google Play (y conviene conservar también el SHA-256 de la clave de subida si hacés instalaciones locales/debug de prueba).

Archivo en `brusan-web`: `public/.well-known/assetlinks.json`

```json
[
  {
    "relation": ["delegate_permission/common.handle_all_urls"],
    "target": {
      "namespace": "android_app",
      "package_name": "ar.brusan.moodtone",
      "sha256_cert_fingerprints": [
        "PEGAR_AQUI_SHA256_DE_PLAY_APP_SIGNING",
        "CB:A6:2D:7E:EB:13:82:C2:58:4B:AC:45:30:66:FD:CD:C9:1C:EC:2B:81:15:A6:D9:EC:17:C1:57:BE:A9:4B:46"
      ]
    }
  }
]
```

Después de desplegar `brusan-web`, validá la verificación en un dispositivo real:

```bash
adb shell pm verify-app-links --re-verify ar.brusan.moodtone
adb shell pm get-app-links ar.brusan.moodtone
```

También podés comprobar el estado directo en **Play Console → Crecimiento → Vínculos directos (Deep links)**.

---

## 5. Cómo guardar secretos en GitHub Actions (`.github/workflows/mobile-release.yml`)

En `github.com/davidbrum25/moodtone` → **Settings → Secrets and variables → Actions → New repository secret**:

1. Generá el texto Base64 del keystore localmente (sin pegarlo en el código ni en logs):

   ```bash
   base64 -w 0 /home/antigravity/moodtone-signing/moodtone-upload.jks > /tmp/moodtone-upload.b64
   ```

   Copiá el contenido a GitHub Secret y borrá el temporal al instante:

   ```bash
   rm -f /tmp/moodtone-upload.b64
   ```

2. Cargá estos secretos en el repositorio:

   | Secret | Contenido |
   | :--- | :--- |
   | `ANDROID_KEYSTORE_BASE64` | Contenido Base64 de `moodtone-upload.jks` |
   | `ANDROID_KEYSTORE_PASSWORD` | Contraseña del keystore (desde tu gestor) |
   | `ANDROID_KEY_ALIAS` | `moodtone-upload` |
   | `ANDROID_KEY_PASSWORD` | Contraseña de la clave privada (desde tu gestor) |

3. El workflow decodifica el keystore en un archivo temporal en el runner, genera `mobile/android/key.properties`, compila el `.aab` y el `.apk` firmados, y borra ambos archivos en un paso `if: always()`.

---

## 6. Rotación de la clave de subida (si alguna vez se pierde o se compromete)

1. Generá un nuevo keystore con `mobile/scripts/setup-signing.sh` (o `keytool -genkeypair`).
2. Exportá solo el certificado público `.pem` (sin la clave privada):

   ```bash
   keytool -export -rfc -keystore /ruta/nuevo-upload.jks -alias moodtone-upload -file upload_certificate.pem
   ```

3. En Play Console → **Firma de la app de Google Play → Solicitar restablecimiento de la clave de subida**, adjuntá `upload_certificate.pem`.
4. Google habilita la nueva clave en ~48 hs sin afectar las instalaciones existentes ni el `assetlinks.json` (la clave de firma de la app no cambia).
5. Actualizá los secretos `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` y `ANDROID_KEY_PASSWORD` en GitHub Actions.
