package com.skillbox.app

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import androidx.documentfile.provider.DocumentFile
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class SafHelper(private val activity: Activity) : MethodChannel.MethodCallHandler {

    private var pendingPickResult: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickFolder" -> pickFolder(result)
            "getFolderInfo" -> {
                val uriStr = call.argument<String>("treeUri")
                result.success(getFolderInfo(uriStr))
            }
            "listFiles" -> {
                val uriStr = call.argument<String>("treeUri")
                if (uriStr.isNullOrEmpty()) {
                    result.error("INVALID_URI", "Tree URI is empty", null)
                    return
                }
                Thread {
                    try {
                        val list = listFilesRecursive(Uri.parse(uriStr))
                        activity.runOnUiThread { result.success(list) }
                    } catch (e: Exception) {
                        activity.runOnUiThread { result.error("SAF_LIST_ERROR", e.message, null) }
                    }
                }.start()
            }
            "readFile" -> {
                val uriStr = call.argument<String>("treeUri")
                val relativePath = call.argument<String>("relativePath")
                if (uriStr.isNullOrEmpty() || relativePath.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "treeUri and relativePath are required", null)
                    return
                }
                Thread {
                    try {
                        val bytes = readFileBytes(Uri.parse(uriStr), relativePath)
                        activity.runOnUiThread { result.success(bytes) }
                    } catch (e: Exception) {
                        activity.runOnUiThread { result.error("SAF_READ_ERROR", e.message, null) }
                    }
                }.start()
            }
            "writeFile" -> {
                val uriStr = call.argument<String>("treeUri")
                val relativePath = call.argument<String>("relativePath")
                val bytes = call.argument<ByteArray>("bytes")
                val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                if (uriStr.isNullOrEmpty() || relativePath.isNullOrEmpty() || bytes == null) {
                    result.error("INVALID_ARGS", "treeUri, relativePath and bytes are required", null)
                    return
                }
                Thread {
                    try {
                        writeFileBytes(Uri.parse(uriStr), relativePath, bytes, mimeType)
                        activity.runOnUiThread { result.success(true) }
                    } catch (e: Exception) {
                        activity.runOnUiThread { result.error("SAF_WRITE_ERROR", e.message, null) }
                    }
                }.start()
            }
            "deleteFile" -> {
                val uriStr = call.argument<String>("treeUri")
                val relativePath = call.argument<String>("relativePath")
                if (uriStr.isNullOrEmpty() || relativePath.isNullOrEmpty()) {
                    result.error("INVALID_ARGS", "treeUri and relativePath are required", null)
                    return
                }
                Thread {
                    try {
                        val deleted = deleteRelativePath(Uri.parse(uriStr), relativePath)
                        activity.runOnUiThread { result.success(deleted) }
                    } catch (e: Exception) {
                        activity.runOnUiThread { result.error("SAF_DELETE_ERROR", e.message, null) }
                    }
                }.start()
            }
            "releaseFolder" -> {
                val uriStr = call.argument<String>("treeUri")
                if (!uriStr.isNullOrEmpty()) {
                    try {
                        val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                        activity.contentResolver.releasePersistableUriPermission(
                            Uri.parse(uriStr),
                            flags
                        )
                    } catch (_: Exception) {
                    }
                }
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun pickFolder(result: MethodChannel.Result) {
        if (pendingPickResult != null) {
            result.error("ALREADY_ACTIVE", "Folder picker already open", null)
            return
        }
        pendingPickResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                    Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
            )
        }
        activity.startActivityForResult(intent, REQUEST_PICK_TREE)
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_PICK_TREE) return false
        val result = pendingPickResult ?: return true
        pendingPickResult = null

        if (resultCode != Activity.RESULT_OK || data?.data == null) {
            result.success(null)
            return true
        }

        val uri = data.data!!
        val takeFlags = (data.flags and (
            Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        )).let {
            if (it == 0) {
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            } else {
                it
            }
        }
        try {
            activity.contentResolver.takePersistableUriPermission(uri, takeFlags)
        } catch (_: SecurityException) {
            // Some virtual cloud providers may not grant persistable flags strictly
        }

        val doc = DocumentFile.fromTreeUri(activity, uri)
        result.success(
            mapOf(
                "uri" to uri.toString(),
                "name" to (doc?.name ?: uri.lastPathSegment ?: "پوشه انتخابی"),
                "canWrite" to (doc?.canWrite() ?: false)
            )
        )
        return true
    }

    private fun getFolderInfo(uriStr: String?): Map<String, Any>? {
        if (uriStr.isNullOrEmpty()) return null
        return try {
            val uri = Uri.parse(uriStr)
            val doc = DocumentFile.fromTreeUri(activity, uri) ?: return null
            if (!doc.exists()) return null
            mapOf(
                "uri" to uri.toString(),
                "name" to (doc.name ?: "پوشه همگام‌سازی"),
                "canWrite" to doc.canWrite()
            )
        } catch (_: Exception) {
            null
        }
    }

    private fun listFilesRecursive(treeUri: Uri): List<Map<String, Any>> {
        val root = DocumentFile.fromTreeUri(activity, treeUri) ?: return emptyList()
        val results = mutableListOf<Map<String, Any>>()
        walk(root, "", results)
        return results
    }

    private fun walk(
        dir: DocumentFile,
        prefix: String,
        out: MutableList<Map<String, Any>>
    ) {
        val children = dir.listFiles()
        for (child in children) {
            val name = child.name ?: continue
            val rel = if (prefix.isEmpty()) name else "$prefix/$name"
            if (child.isDirectory) {
                walk(child, rel, out)
            } else if (child.isFile) {
                out.add(
                    mapOf(
                        "path" to rel,
                        "size" to child.length(),
                        "lastModified" to child.lastModified()
                    )
                )
            }
        }
    }

    private fun findFile(treeUri: Uri, relativePath: String): DocumentFile? {
        var current = DocumentFile.fromTreeUri(activity, treeUri) ?: return null
        val segments = relativePath.trim('/').split('/').filter { it.isNotEmpty() }
        for (segment in segments) {
            current = current.findFile(segment) ?: return null
        }
        return current
    }

    private fun readFileBytes(treeUri: Uri, relativePath: String): ByteArray? {
        val file = findFile(treeUri, relativePath) ?: return null
        if (!file.isFile) return null
        activity.contentResolver.openInputStream(file.uri)?.use { input ->
            val buffer = ByteArrayOutputStream()
            input.copyTo(buffer)
            return buffer.toByteArray()
        }
        return null
    }

    private fun writeFileBytes(
        treeUri: Uri,
        relativePath: String,
        bytes: ByteArray,
        mimeType: String
    ) {
        val root = DocumentFile.fromTreeUri(activity, treeUri)
            ?: throw IllegalStateException("Cannot access selected SAF folder")
        val segments = relativePath.trim('/').split('/').filter { it.isNotEmpty() }
        if (segments.isEmpty()) throw IllegalArgumentException("Empty relative path")

        var dir = root
        for (i in 0 until segments.size - 1) {
            val part = segments[i]
            val existing = dir.findFile(part)
            dir = if (existing != null && existing.isDirectory) {
                existing
            } else {
                dir.createDirectory(part)
                    ?: throw IllegalStateException("Cannot create directory: $part")
            }
        }

        val fileName = segments.last()
        val existingFile = dir.findFile(fileName)
        val targetFile = if (existingFile != null && existingFile.isFile) {
            existingFile
        } else {
            // Avoid Android auto-renaming extensions like .md -> .md.txt by passing generic mime when needed
            val safeMime = if (fileName.endsWith(".md") || fileName.endsWith(".json") || fileName.endsWith(".yaml")) {
                "application/octet-stream"
            } else {
                mimeType
            }
            dir.createFile(safeMime, fileName)
                ?: throw IllegalStateException("Cannot create file: $fileName")
        }

        activity.contentResolver.openOutputStream(targetFile.uri, "wt")?.use { out ->
            out.write(bytes)
            out.flush()
        } ?: throw IllegalStateException("Cannot open output stream for $fileName")
    }

    private fun deleteRelativePath(treeUri: Uri, relativePath: String): Boolean {
        val target = findFile(treeUri, relativePath) ?: return false
        return try {
            DocumentsContract.deleteDocument(activity.contentResolver, target.uri)
        } catch (_: Exception) {
            target.delete()
        }
    }

    companion object {
        private const val REQUEST_PICK_TREE = 4401
    }
}
