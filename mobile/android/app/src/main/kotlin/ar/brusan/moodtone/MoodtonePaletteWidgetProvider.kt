package ar.brusan.moodtone

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.util.Locale
import kotlin.math.pow

class MoodtonePaletteWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "moodtone_widget_prefs"
        const val KEY_CURRENT_PALETTE = "current_palette"
        const val ACTION_COPY_HEX = "ar.brusan.moodtone.ACTION_COPY_HEX"
        const val EXTRA_HEX = "hex"

        private const val MAX_SWATCHES = 6

        private val FALLBACK_COLORS = listOf(
            "#121110",
            "#24201B",
            "#D4A359",
            "#2589BD",
            "#F4F1EA",
        )

        private val SWATCH_CONTAINER_IDS = intArrayOf(
            R.id.swatch_0,
            R.id.swatch_1,
            R.id.swatch_2,
            R.id.swatch_3,
            R.id.swatch_4,
            R.id.swatch_5,
        )

        private val SWATCH_LABEL_IDS = intArrayOf(
            R.id.swatch_hex_0,
            R.id.swatch_hex_1,
            R.id.swatch_hex_2,
            R.id.swatch_hex_3,
            R.id.swatch_hex_4,
            R.id.swatch_hex_5,
        )

        fun savePaletteJson(context: Context, json: String) {
            context
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_CURRENT_PALETTE, json)
                .apply()
        }

        fun updateAllWidgets(context: Context) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, MoodtonePaletteWidgetProvider::class.java)
            val ids = appWidgetManager.getAppWidgetIds(componentName)
            for (appWidgetId in ids) {
                updateWidget(context, appWidgetManager, appWidgetId)
            }
        }

        fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val palette = loadPalette(context)
            val views = RemoteViews(context.packageName, R.layout.moodtone_widget)

            views.setTextViewText(R.id.widget_palette_name, palette.name)
            views.setTextViewText(
                R.id.widget_mode_badge,
                formatModeBadge(context, palette.mode),
            )

            // Tapping the header launches Moodtone.
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                action = Intent.ACTION_MAIN
                addCategory(Intent.CATEGORY_LAUNCHER)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val launchPendingIntent = PendingIntent.getActivity(
                context,
                appWidgetId * 10 + 9,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_header, launchPendingIntent)

            val visibleColors = palette.colors.take(MAX_SWATCHES)
            for (i in 0 until MAX_SWATCHES) {
                val containerId = SWATCH_CONTAINER_IDS[i]
                val labelId = SWATCH_LABEL_IDS[i]
                if (i < visibleColors.size) {
                    val normalizedHex = normalizeHex(visibleColors[i]) ?: "#24201B"
                    val bgColor = parseColorSafe(normalizedHex)
                    val inkColor = contrastingTextColor(bgColor)

                    views.setViewVisibility(containerId, View.VISIBLE)
                    views.setInt(containerId, "setBackgroundColor", bgColor)
                    views.setTextViewText(labelId, normalizedHex)
                    views.setTextColor(labelId, inkColor)
                    views.setContentDescription(containerId, normalizedHex)

                    val copyIntent = Intent(context, MoodtoneWidgetCopyReceiver::class.java).apply {
                        action = ACTION_COPY_HEX
                        putExtra(EXTRA_HEX, normalizedHex)
                    }
                    val copyPendingIntent = PendingIntent.getBroadcast(
                        context,
                        appWidgetId * 10 + i,
                        copyIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    )
                    views.setOnClickPendingIntent(containerId, copyPendingIntent)
                } else {
                    views.setViewVisibility(containerId, View.GONE)
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private data class WidgetPalette(
            val name: String,
            val mode: String,
            val colors: List<String>,
        )

        private fun loadPalette(context: Context): WidgetPalette {
            val fallbackName = context.getString(R.string.widget_fallback_name)
            val fallbackMode = context.getString(R.string.widget_fallback_mode)
            val raw = context
                .getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .getString(KEY_CURRENT_PALETTE, null)
                ?: return WidgetPalette(fallbackName, fallbackMode, FALLBACK_COLORS)

            return try {
                val obj = JSONObject(raw)
                val name = obj.optString("name").trim().ifEmpty { fallbackName }
                val mode = obj.optString("mode").trim().ifEmpty { fallbackMode }
                val colorsArray = obj.optJSONArray("colors")
                val colors = mutableListOf<String>()
                if (colorsArray != null) {
                    for (i in 0 until minOf(colorsArray.length(), MAX_SWATCHES)) {
                        val hex = normalizeHex(colorsArray.optString(i))
                        if (hex != null) {
                            colors.add(hex)
                        }
                    }
                }
                WidgetPalette(
                    name = name,
                    mode = mode,
                    colors = if (colors.isNotEmpty()) colors else FALLBACK_COLORS,
                )
            } catch (_: Exception) {
                WidgetPalette(fallbackName, fallbackMode, FALLBACK_COLORS)
            }
        }

        private fun formatModeBadge(context: Context, rawMode: String): String {
            val isSpanish = isSpanishLocale(context)
            return when (rawMode.trim().lowercase(Locale.ROOT)) {
                "shades" -> if (isSpanish) "SOMBRAS" else "SHADES"
                "tones" -> if (isSpanish) "TONOS" else "TONES"
                "harmonies" -> if (isSpanish) "ARMONÍAS" else "HARMONIES"
                "complementary" -> if (isSpanish) "COMPLEMENT." else "COMPLEM."
                "split-complementary" -> if (isSpanish) "DIVIDIDO" else "SPLIT"
                "triadic" -> if (isSpanish) "TRIÁDICO" else "TRIADIC"
                "tetradic" -> if (isSpanish) "TETRÁDICO" else "TETRADIC"
                "monochromatic" -> if (isSpanish) "MONO" else "MONO"
                "tints" -> if (isSpanish) "MATICES" else "TINTS"
                else -> rawMode.replace("-", " ").uppercase(Locale.ROOT).take(12)
            }
        }

        private fun isSpanishLocale(context: Context): Boolean {
            val locales = context.resources.configuration.locales
            val locale = if (locales.isEmpty) null else locales[0]
            return locale?.language?.lowercase(Locale.ROOT)?.startsWith("es") == true
        }

        internal fun normalizeHex(raw: String?): String? {
            if (raw.isNullOrBlank()) return null
            val stripped = raw.trim().removePrefix("#").uppercase(Locale.ROOT)
            return when (stripped.length) {
                3 -> {
                    if (!stripped.all(::isHexDigit)) return null
                    "#${stripped[0]}${stripped[0]}${stripped[1]}${stripped[1]}${stripped[2]}${stripped[2]}"
                }
                6 -> {
                    if (!stripped.all(::isHexDigit)) return null
                    "#$stripped"
                }
                else -> null
            }
        }

        private fun isHexDigit(ch: Char): Boolean {
            return ch in '0'..'9' || ch in 'A'..'F'
        }

        private fun parseColorSafe(hex: String): Int {
            return try {
                Color.parseColor(hex)
            } catch (_: Exception) {
                Color.parseColor("#24201B")
            }
        }

        private fun linearizeChannel(channel8: Int): Double {
            val c = channel8 / 255.0
            return if (c <= 0.04045) c / 12.92 else ((c + 0.055) / 1.055).pow(2.4)
        }

        private fun relativeLuminance(colorInt: Int): Double {
            val r = linearizeChannel(Color.red(colorInt))
            val g = linearizeChannel(Color.green(colorInt))
            val b = linearizeChannel(Color.blue(colorInt))
            return 0.2126 * r + 0.7152 * g + 0.0722 * b
        }

        private fun contrastRatio(l1: Double, l2: Double): Double {
            val lighter = maxOf(l1, l2)
            val darker = minOf(l1, l2)
            return (lighter + 0.05) / (darker + 0.05)
        }

        private fun contrastingTextColor(bgColor: Int): Int {
            val darkInk = Color.parseColor("#121110")
            val lightInk = Color.parseColor("#F4F1EA")
            val bgLum = relativeLuminance(bgColor)
            val darkRatio = contrastRatio(bgLum, relativeLuminance(darkInk))
            val lightRatio = contrastRatio(bgLum, relativeLuminance(lightInk))
            return if (darkRatio >= lightRatio) darkInk else lightInk
        }
    }
}
