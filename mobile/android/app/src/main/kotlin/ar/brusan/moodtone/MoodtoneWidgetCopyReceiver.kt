package ar.brusan.moodtone

import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.widget.Toast

class MoodtoneWidgetCopyReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != MoodtonePaletteWidgetProvider.ACTION_COPY_HEX) return
        val hex = MoodtonePaletteWidgetProvider.normalizeHex(
            intent.getStringExtra(MoodtonePaletteWidgetProvider.EXTRA_HEX),
        ) ?: return

        val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
            ?: return
        clipboard.setPrimaryClip(ClipData.newPlainText("HEX", hex))

        val message = context.getString(R.string.widget_copied_prefix, hex)
        Toast.makeText(context, message, Toast.LENGTH_SHORT).show()
    }
}
