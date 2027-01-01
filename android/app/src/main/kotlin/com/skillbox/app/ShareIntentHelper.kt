package com.skillbox.app

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import java.io.File
import java.io.FileOutputStream

class ShareIntentHelper(private val context: Context) {

    private var pendingPayload: Map<String, Any?>? = null

    fun captureIntent(intent: Intent?) {
        if (intent == null) return
        val action = intent.action ?: return
        if (action != Intent.ACTION_SEND && action != Intent.ACTION_SEND_MULTIPLE) return

        val sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)
        val sharedSubject = intent.getStringExtra(Intent.EXTRA_SUBJECT)
        val filePaths = mutableListOf<Map<String, String>>()

        when (action) {
            Intent.ACTION_SEND -> {
                val uri = getParcelableUri(intent, Intent.EXTRA_STREAM)
                if (uri != null) {
                    copyUriToCache(uri)?.let { filePaths.add(it) }
                }
            }
            Intent.ACTION_SEND_MULTIPLE -> {
                val uris = getParcelableUriList(intent, Intent.EXTRA_STREAM)
                for (uri in uris) {
                    copyUriToCache(uri)?.let { filePaths.add(it) }
                }
            }
        }

        if (!sharedText.isNullOrBlank() || filePaths.isNotEmpty()) {
            pendingPayload = mapOf(
                "text" to sharedText,
                "subject" to sharedSubject,
                "files" to filePaths
            )
            // Clear action so configuration changes don't replay the same import
            intent.action = Intent.ACTION_MAIN
        }
    }

    fun consumePendingPayload(): Map<String, Any?>? {
        val current = pendingPayload
        pendingPayload = null
        return current
    }

    @Suppress("DEPRECATION")
    private fun getParcelableUri(intent: Intent, key: String): Uri? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(key, Uri::class.java)
        } else {
            intent.getParcelableExtra(key)
        }
    }

    @Suppress("DEPRECATION")
    private fun getParcelableUriList(intent: Intent, key: String): List<Uri> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableArrayListExtra(key, Uri::class.java) ?: emptyList()
        } else {
            intent.getParcelableArrayListExtra<Uri>(key) ?: emptyList()
        }
    }

    private fun copyUriToCache(uri: Uri): Map<String, String>? {
        return try {
            val fileName = resolveFileName(uri) ?: "shared_${System.currentTimeMillis()}"
            val safeName = fileName.replace(Regex("[/\\\\:*?\"<>|]"), "_")
            val cacheDir = File(context.cacheDir, "shared_imports").apply { mkdirs() }
            val destFile = File(cacheDir, "${System.currentTimeMillis()}_$safeName")
            context.contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(destFile).use { output ->
                    input.copyTo(output)
                }
            } ?: return null
            mapOf(
                "path" to destFile.absolutePath,
                "name" to fileName
            )
        } catch (_: Exception) {
            null
        }
    }

    private fun resolveFileName(uri: Uri): String? {
        if (uri.scheme == "content") {
            context.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                if (nameIndex >= 0 && cursor.moveToFirst()) {
                    return cursor.getString(nameIndex)
                }
            }
        }
        return uri.lastPathSegment
    }
}
