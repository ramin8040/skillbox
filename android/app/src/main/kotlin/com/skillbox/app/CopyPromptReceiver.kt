package com.skillbox.app

import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.widget.Toast

class CopyPromptReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_COPY_PROMPT) return
        val prefs = context.getSharedPreferences(SkillBoxWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
        if (prefs.getBoolean(SkillBoxWidgetProvider.KEY_LOCK_ENABLED, false)) {
            // Security guard: never copy directly from broadcast when lock is enabled
            return
        }
        val text = intent.getStringExtra(EXTRA_PROMPT_BODY) ?: return
        copyTextToClipboard(context, text, showToast = true)
    }

    companion object {
        const val ACTION_COPY_PROMPT = "com.skillbox.app.ACTION_COPY_PROMPT"
        const val EXTRA_PROMPT_BODY = "com.skillbox.app.EXTRA_PROMPT_BODY"

        fun copyTextToClipboard(context: Context, text: String, showToast: Boolean) {
            val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            clipboard.setPrimaryClip(ClipData.newPlainText("SkillBox Prompt", text))
            if (showToast) {
                Toast.makeText(context, "پرامپت کپی شد", Toast.LENGTH_SHORT).show()
            }
        }
    }
}
