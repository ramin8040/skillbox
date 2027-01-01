package com.skillbox.app

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    private lateinit var safHelper: SafHelper
    private lateinit var shareIntentHelper: ShareIntentHelper
    private var shareChannel: MethodChannel? = null
    private var widgetChannel: MethodChannel? = null
    private var pendingWidgetPromptId: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIncomingWidgetIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        safHelper = SafHelper(this)
        MethodChannel(messenger, "com.skillbox.app/saf").setMethodCallHandler(safHelper)

        shareIntentHelper = ShareIntentHelper(this)
        shareIntentHelper.captureIntent(intent)
        shareChannel = MethodChannel(messenger, "com.skillbox.app/share_intent").also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialSharedPayload" -> {
                        val payload = shareIntentHelper.consumePendingPayload()
                        result.success(payload)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        widgetChannel = MethodChannel(messenger, "com.skillbox.app/widget").also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "updatePinnedPrompts" -> {
                        @Suppress("UNCHECKED_CAST")
                        val items = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                        val lockEnabled = call.argument<Boolean>("lockEnabled") ?: false
                        SkillBoxWidgetProvider.saveWidgetData(this, items, lockEnabled)
                        SkillBoxWidgetProvider.refreshAllWidgets(this)
                        result.success(true)
                    }
                    "consumePendingWidgetPromptId" -> {
                        val id = pendingWidgetPromptId
                        pendingWidgetPromptId = null
                        result.success(id)
                    }
                    "copyToClipboard" -> {
                        val text = call.argument<String>("text") ?: ""
                        CopyPromptReceiver.copyTextToClipboard(this, text, showToast = false)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)

        if (handleIncomingWidgetIntent(intent)) {
            widgetChannel?.invokeMethod("onWidgetPromptRequested", pendingWidgetPromptId)
            return
        }

        shareIntentHelper.captureIntent(intent)
        val payload = shareIntentHelper.consumePendingPayload()
        if (payload != null) {
            shareChannel?.invokeMethod("onSharedPayload", payload)
        }
    }

    private fun handleIncomingWidgetIntent(intent: Intent?): Boolean {
        val promptId = intent?.getStringExtra(EXTRA_WIDGET_PROMPT_ID)
        if (!promptId.isNullOrEmpty()) {
            pendingWidgetPromptId = promptId
            intent.removeExtra(EXTRA_WIDGET_PROMPT_ID)
            return true
        }
        return false
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (safHelper.handleActivityResult(requestCode, resultCode, data)) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    companion object {
        const val EXTRA_WIDGET_PROMPT_ID = "com.skillbox.app.EXTRA_WIDGET_PROMPT_ID"
    }
}
