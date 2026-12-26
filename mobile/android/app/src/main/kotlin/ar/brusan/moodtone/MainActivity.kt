package ar.brusan.moodtone

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.webkit.MimeTypeMap
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val NATIVE_CHANNEL = "ar.brusan.moodtone/native"
        private const val EVENTS_CHANNEL = "ar.brusan.moodtone/events"
        private const val MAX_SHARED_IMAGE_BYTES = 25L * 1024L * 1024L
        private const val MAX_SHARED_TEXT_BYTES = 512 * 1024
        private const val COPY_BUFFER_SIZE = 16 * 1024
        private const val SHARED_IMPORT_PREFIX = "shared_import_"
        private const val MAX_CACHED_IMPORTS = 5
        private const val CACHE_MAX_AGE_MS = 24L * 60L * 60L * 1000L

        private val ALLOWED_IMAGE_EXTS = setOf(
            "jpg", "jpeg", "png", "webp", "gif", "heic", "heif", "bmp",
        )
    }

    private var eventSink: EventChannel.EventSink? = null
    private var pendingInitialEvent: Map<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        val insetsController = WindowInsetsControllerCompat(window, window.decorView)
        insetsController.isAppearanceLightStatusBars = false
        insetsController.isAppearanceLightNavigationBars = false

        if (savedInstanceState == null) {
            pendingInitialEvent = extractIncomingEvent(intent)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val event = extractIncomingEvent(intent) ?: return
        val sink = eventSink
        if (sink != null) {
            sink.success(event)
        } else {
            pendingInitialEvent = event
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENTS_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NATIVE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateWidget" -> {
                        val json = call.arguments as? String
                        if (json.isNullOrBlank()) {
                            result.error("INVALID_ARGUMENT", "Palette JSON string is required.", null)
                            return@setMethodCallHandler
                        }
                        MoodtonePaletteWidgetProvider.savePaletteJson(this, json)
                        MoodtonePaletteWidgetProvider.updateAllWidgets(this)
                        result.success(null)
                    }

                    "requestPinWidget" -> {
                        val json = call.arguments as? String
                        if (!json.isNullOrBlank()) {
                            MoodtonePaletteWidgetProvider.savePaletteJson(this, json)
                            MoodtonePaletteWidgetProvider.updateAllWidgets(this)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val appWidgetManager = AppWidgetManager.getInstance(this)
                            if (appWidgetManager.isRequestPinAppWidgetSupported) {
                                val provider = ComponentName(
                                    this,
                                    MoodtonePaletteWidgetProvider::class.java,
                                )
                                val requested = appWidgetManager.requestPinAppWidget(provider, null, null)
                                result.success(requested)
                            } else {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }

                    "getInitialIntent" -> {
                        val event = pendingInitialEvent
                        pendingInitialEvent = null
                        result.success(event)
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        eventSink = null
        super.onDestroy()
    }

    private fun extractIncomingEvent(intent: Intent?): Map<String, String>? {
        if (intent == null) return null
        return when (intent.action) {
            Intent.ACTION_SEND -> handleSendIntent(intent)
            Intent.ACTION_VIEW -> handleViewIntent(intent)
            else -> null
        }
    }

    private fun handleSendIntent(intent: Intent): Map<String, String>? {
        val mimeType = intent.type.orEmpty().lowercase()
        return when {
            mimeType.startsWith("image/") -> {
                val streamUri = extractStreamUri(intent) ?: return null
                val cachedPath = copySharedImageToCache(streamUri) ?: return null
                mapOf("type" to "sharedImage", "value" to cachedPath)
            }

            mimeType.startsWith("text/plain") -> {
                val sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)
                    ?.trim()
                    ?.takeIf { it.isNotEmpty() }
                    ?: return null
                val bounded = sharedText.toByteArray(Charsets.UTF_8)
                if (bounded.size > MAX_SHARED_TEXT_BYTES) {
                    return null
                }
                mapOf("type" to "sharedText", "value" to sharedText)
            }

            else -> null
        }
    }

    private fun handleViewIntent(intent: Intent): Map<String, String>? {
        val data = intent.data ?: return null
        val scheme = data.scheme?.lowercase().orEmpty()
        val host = data.host?.lowercase().orEmpty()
        val path = data.path.orEmpty()

        if (scheme == "moodtone" ||
            (scheme == "https" && host == "brusan.ar" && path.startsWith("/moodtone"))
        ) {
            return mapOf("type" to "deepLink", "value" to data.toString())
        }

        if (scheme == "content" || scheme == "file") {
            if (!isSafeExternalUri(data)) return null
            val text = readUtf8WithCap(data, MAX_SHARED_TEXT_BYTES) ?: return null
            if (text.isBlank()) return null
            return mapOf("type" to "sharedText", "value" to text)
        }

        return null
    }

    @Suppress("DEPRECATION")
    private fun extractStreamUri(intent: Intent): Uri? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }
    }

    private fun isSafeExternalUri(uri: Uri): Boolean {
        val scheme = uri.scheme?.lowercase().orEmpty()
        if (scheme == "content") return true
        if (scheme != "file") return false
        val path = uri.path ?: return false
        return try {
            val targetCanonical = File(path).canonicalPath
            val dataCanonical = File(applicationInfo.dataDir).canonicalPath
            !targetCanonical.startsWith(dataCanonical + File.separator) &&
                targetCanonical != dataCanonical
        } catch (_: Exception) {
            false
        }
    }

    private fun copySharedImageToCache(uri: Uri): String? {
        val scheme = uri.scheme?.lowercase().orEmpty()
        if (scheme != "content" && scheme != "file") return null
        if (!isSafeExternalUri(uri)) return null

        cleanupOldCachedImports()

        val ext = resolveSafeImageExtension(uri)
        val outFile = File(cacheDir, "${SHARED_IMPORT_PREFIX}${System.currentTimeMillis()}.$ext")
        return try {
            val input = contentResolver.openInputStream(uri) ?: return null
            input.use { stream ->
                FileOutputStream(outFile).use { output ->
                    val buffer = ByteArray(COPY_BUFFER_SIZE)
                    var total = 0L
                    while (true) {
                        val read = stream.read(buffer)
                        if (read == -1) break
                        total += read
                        if (total > MAX_SHARED_IMAGE_BYTES) {
                            output.close()
                            outFile.delete()
                            return null
                        }
                        output.write(buffer, 0, read)
                    }
                    if (total == 0L) {
                        output.close()
                        outFile.delete()
                        return null
                    }
                }
            }
            outFile.absolutePath
        } catch (_: Exception) {
            outFile.delete()
            null
        }
    }

    private fun resolveSafeImageExtension(uri: Uri): String {
        val mime = try {
            contentResolver.getType(uri)
        } catch (_: Exception) {
            null
        }
        val mapped = mime
            ?.let { MimeTypeMap.getSingleton().getExtensionFromMimeType(it.lowercase()) }
            ?.lowercase()
        if (mapped != null && mapped in ALLOWED_IMAGE_EXTS) {
            return mapped
        }
        val suffix = uri.lastPathSegment
            ?.substringAfterLast('.', missingDelimiterValue = "")
            ?.lowercase()
        return if (suffix != null && suffix in ALLOWED_IMAGE_EXTS) suffix else "jpg"
    }

    private fun readUtf8WithCap(uri: Uri, maxBytes: Int): String? {
        return try {
            val input = contentResolver.openInputStream(uri) ?: return null
            input.use { stream ->
                val out = ByteArrayOutputStream()
                val buffer = ByteArray(COPY_BUFFER_SIZE)
                var total = 0
                while (true) {
                    val read = stream.read(buffer)
                    if (read == -1) break
                    total += read
                    if (total > maxBytes) {
                        return null
                    }
                    out.write(buffer, 0, read)
                }
                if (total == 0) return null
                out.toString(Charsets.UTF_8.name())
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun cleanupOldCachedImports() {
        val now = System.currentTimeMillis()
        val files = cacheDir
            .listFiles { file -> file.isFile && file.name.startsWith(SHARED_IMPORT_PREFIX) }
            ?.sortedByDescending { it.lastModified() }
            ?: return

        files.forEachIndexed { index, file ->
            if (index >= MAX_CACHED_IMPORTS - 1 || now - file.lastModified() > CACHE_MAX_AGE_MS) {
                file.delete()
            }
        }
    }
}
