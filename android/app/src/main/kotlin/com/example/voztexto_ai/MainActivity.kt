package com.example.voztexto_ai

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.ArrayDeque

class MainActivity : AudioServiceActivity() {
    private val channelName = "com.example.voztexto_ai/output_directory"
    private val requestDirectory = 4201
    private val requestVideoFolder = 4203
    private val requestMediaFolder = 4204
    private var pendingDirectoryResult: MethodChannel.Result? = null
    private var pendingVideoFolderResult: MethodChannel.Result? = null
    private var pendingMediaFolderResult: MethodChannel.Result? = null

    private val audioExtensions = setOf(
        "aac", "aiff", "alac", "flac", "m4a", "mp3", "oga", "ogg", "opus", "wav", "wma",
    )
    private val videoExtensions = setOf(
        "3gp", "avi", "m4v", "mkv", "mov", "mp4", "mpeg", "mpg", "mts", "ts", "webm",
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickOutputDirectory" -> pickOutputDirectory(result)
                    "getDirectoryName" -> {
                        val uri = call.argument<String>("uri")
                        if (uri.isNullOrBlank()) {
                            result.error("INVALID_URI", "Pasta inválida", null)
                        } else {
                            result.success(getDocumentName(Uri.parse(uri)))
                        }
                    }
                    "openOutputDocument" -> {
                        val uri = call.argument<String>("uri")
                        val mimeType = call.argument<String>("mimeType") ?: "audio/mpeg"
                        if (uri.isNullOrBlank()) {
                            result.error("INVALID_URI", "Arquivo inválido", null)
                        } else {
                            openOutputDocument(Uri.parse(uri), mimeType, result)
                        }
                    }
                    "createOutputDocument" -> {
                        val fileName = call.argument<String>("fileName")
                        val mimeType = call.argument<String>("mimeType") ?: "audio/mpeg"
                        if (fileName.isNullOrBlank()) {
                            result.error("INVALID_NAME", "Nome de arquivo inválido", null)
                        } else {
                            createOutputDocument(fileName, mimeType, result)
                        }
                    }
                    "deleteOutputDocument" -> {
                        val uri = call.argument<String>("uri")
                        if (uri.isNullOrBlank()) {
                            result.error("INVALID_URI", "Arquivo inválido", null)
                        } else {
                            deleteOutputDocument(Uri.parse(uri), result)
                        }
                    }
                    "pickVideoFolder" -> pickVideoFolder(result)
                    "pickMediaFolder" -> pickMediaFolder(result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun launchFolderPicker(
        requestCode: Int,
        writeAccess: Boolean,
        assignResult: (MethodChannel.Result?) -> Unit,
        previousResult: () -> MethodChannel.Result?,
        result: MethodChannel.Result,
    ) {
        previousResult()?.let { stale ->
            assignResult(null)
            try {
                stale.success(null)
            } catch (_: Exception) {
            }
        }
        assignResult(result)
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            if (writeAccess) {
                addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            }
            addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_PREFIX_URI_PERMISSION)
        }
        try {
            startActivityForResult(intent, requestCode)
        } catch (error: Exception) {
            assignResult(null)
            result.error(
                "PICKER_UNAVAILABLE",
                "Não foi possível abrir o seletor de pastas do dispositivo",
                error.message,
            )
        }
    }

    private fun pickOutputDirectory(result: MethodChannel.Result) {
        launchFolderPicker(
            requestCode = requestDirectory,
            writeAccess = true,
            assignResult = { pendingDirectoryResult = it },
            previousResult = { pendingDirectoryResult },
            result = result,
        )
    }

    private fun pickVideoFolder(result: MethodChannel.Result) {
        launchFolderPicker(
            requestCode = requestVideoFolder,
            writeAccess = false,
            assignResult = { pendingVideoFolderResult = it },
            previousResult = { pendingVideoFolderResult },
            result = result,
        )
    }

    private fun pickMediaFolder(result: MethodChannel.Result) {
        launchFolderPicker(
            requestCode = requestMediaFolder,
            writeAccess = false,
            assignResult = { pendingMediaFolderResult = it },
            previousResult = { pendingMediaFolderResult },
            result = result,
        )
    }

    private fun shouldSkipDirectory(name: String, documentId: String): Boolean {
        if (name.startsWith(".")) return true
        val lowerId = documentId.lowercase()
        return lowerId.endsWith("/android/data") ||
            lowerId.endsWith("/android/obb") ||
            lowerId.contains("/android/data/") ||
            lowerId.contains("/android/obb/")
    }

    private fun listDocuments(
        treeUri: Uri,
        rootDocumentId: String,
        includeAudio: Boolean,
    ): List<Map<String, String>> {
        val files = mutableListOf<Map<String, String>>()
        val queue = ArrayDeque<String>()
        val visited = HashSet<String>()
        val columns = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
        )
        val maxEntries = 5000
        val maxFolders = 500
        var scannedFolders = 0

        queue.add(rootDocumentId)
        visited.add(rootDocumentId)

        while (queue.isNotEmpty() && files.size < maxEntries && scannedFolders < maxFolders) {
            val currentId = queue.removeFirst()
            scannedFolders++
            val childrenUri = try {
                DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, currentId)
            } catch (_: Throwable) {
                continue
            }

            try {
                contentResolver.query(childrenUri, columns, null, null, null)?.use { cursor ->
                    val idIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DOCUMENT_ID)
                    val nameIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_DISPLAY_NAME)
                    val mimeIndex = cursor.getColumnIndex(DocumentsContract.Document.COLUMN_MIME_TYPE)
                    if (idIndex < 0 || nameIndex < 0) return@use

                    while (cursor.moveToNext() && files.size < maxEntries) {
                        val childId = cursor.getString(idIndex) ?: continue
                        val name = cursor.getString(nameIndex) ?: continue
                        val mimeType = if (mimeIndex >= 0) cursor.getString(mimeIndex) ?: "" else ""

                        if (mimeType == DocumentsContract.Document.MIME_TYPE_DIR) {
                            if (!shouldSkipDirectory(name, childId) && visited.add(childId)) {
                                queue.addLast(childId)
                            }
                            continue
                        }

                        val extension = name.substringAfterLast('.', "").lowercase()
                        val kind = when {
                            includeAudio && (mimeType.startsWith("audio/") || extension in audioExtensions) -> "audio"
                            mimeType.startsWith("video/") || extension in videoExtensions -> "video"
                            else -> null
                        } ?: continue

                        val documentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, childId)
                        if (includeAudio) {
                            files.add(mapOf("uri" to documentUri.toString(), "name" to name, "kind" to kind))
                        } else {
                            files.add(mapOf("uri" to documentUri.toString(), "name" to name))
                        }
                    }
                }
            } catch (_: Throwable) {
                // Ignora subpastas inacessíveis ou protegidas pelo sistema sem interromper o resto.
            }
        }
        return files
    }

    private fun tryTakePersistablePermission(treeUri: Uri, data: Intent, writeAccess: Boolean): Boolean {
        try {
            var mask = Intent.FLAG_GRANT_READ_URI_PERMISSION
            if (writeAccess) {
                mask = mask or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            }
            val granted = data.flags and mask
            if (granted == 0) return false
            contentResolver.takePersistableUriPermission(treeUri, granted)
            return true
        } catch (_: Exception) {
            return false
        }
    }

    private fun replySafely(action: () -> Unit) {
        if (isFinishing || isDestroyed) return
        runOnUiThread {
            if (!isFinishing && !isDestroyed) {
                try {
                    action()
                } catch (_: IllegalStateException) {
                }
            }
        }
    }

    private fun createOutputDocument(fileName: String, mimeType: String, result: MethodChannel.Result) {
        val preferences = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
        val contentUri = preferences.getString("flutter.converter_output_directory", null)
            ?: run {
                result.error("NO_DIRECTORY", "Nenhuma pasta foi selecionada", null)
                return
            }

        try {
            val treeUri = Uri.parse(contentUri)
            val documentId = DocumentsContract.getTreeDocumentId(treeUri)
            val parentUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, documentId)
            val documentUri = DocumentsContract.createDocument(
                contentResolver,
                parentUri,
                mimeType,
                fileName,
            )
            result.success(documentUri?.toString())
        } catch (error: Exception) {
            result.error(
                "CREATE_FILE_ERROR",
                "Não foi possível criar o arquivo na pasta selecionada",
                error.message,
            )
        }
    }

    private fun getDocumentName(uri: Uri): String? {
        try {
            val documentId = DocumentsContract.getTreeDocumentId(uri)
            val documentUri = DocumentsContract.buildDocumentUriUsingTree(uri, documentId)

            contentResolver.query(
                documentUri,
                arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val nameIndex = cursor.getColumnIndex(
                        DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                    )
                    if (nameIndex >= 0) return cursor.getString(nameIndex)
                }
            }
        } catch (_: Exception) {
            return null
        }
        return null
    }

    private fun openOutputDocument(uri: Uri, mimeType: String, result: MethodChannel.Result) {
        try {
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, mimeType)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(Intent.createChooser(intent, "Abrir áudio"))
            result.success(null)
        } catch (error: Exception) {
            result.error("OPEN_FILE_ERROR", "Não foi possível abrir o ficheiro de áudio", error.message)
        }
    }

    private fun deleteOutputDocument(uri: Uri, result: MethodChannel.Result) {
        try {
            DocumentsContract.deleteDocument(contentResolver, uri)
            result.success(null)
        } catch (error: Exception) {
            result.error("DELETE_FILE_ERROR", "Não foi possível remover o arquivo incompleto", error.message)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == requestMediaFolder) {
            val result = pendingMediaFolderResult
            pendingMediaFolderResult = null
            val treeUri = data?.data
            if (resultCode != Activity.RESULT_OK || treeUri == null || data == null) {
                result?.success(null)
                return
            }
            try {
                if (!tryTakePersistablePermission(treeUri, data, writeAccess = false)) {
                    result?.error(
                        "PERMISSION_ERROR",
                        "O Android não permitiu manter acesso a esta pasta. Escolha uma pasta pelo seletor do dispositivo.",
                        null,
                    )
                    return
                }
                val documentId = DocumentsContract.getTreeDocumentId(treeUri)
                Thread {
                    try {
                        val files = listDocuments(treeUri, documentId, includeAudio = true)
                            .sortedBy { it["name"]?.lowercase() }
                        replySafely {
                            result?.success(mapOf("folderUri" to treeUri.toString(), "files" to files))
                        }
                    } catch (error: Throwable) {
                        replySafely {
                            result?.error(
                                "LIST_MEDIA_FOLDER_ERROR",
                                "Não foi possível listar esta pasta",
                                error.message,
                            )
                        }
                    }
                }.start()
            } catch (error: Throwable) {
                result?.error("PERMISSION_ERROR", "Não foi possível aceder à pasta", error.message)
            }
            return
        }

        if (requestCode == requestVideoFolder) {
            val result = pendingVideoFolderResult
            pendingVideoFolderResult = null
            val treeUri = data?.data
            if (resultCode != Activity.RESULT_OK || treeUri == null || data == null) {
                result?.success(null)
                return
            }
            try {
                if (!tryTakePersistablePermission(treeUri, data, writeAccess = false)) {
                    result?.error(
                        "PERMISSION_ERROR",
                        "O Android não permitiu manter acesso a esta pasta. Escolha uma pasta pelo seletor do dispositivo.",
                        null,
                    )
                    return
                }
                val documentId = DocumentsContract.getTreeDocumentId(treeUri)
                Thread {
                    try {
                        val videos = listDocuments(treeUri, documentId, includeAudio = false)
                            .sortedBy { it["name"]?.lowercase() }
                        replySafely {
                            result?.success(videos)
                        }
                    } catch (error: Throwable) {
                        replySafely {
                            result?.error(
                                "LIST_VIDEO_FOLDER_ERROR",
                                "Não foi possível aceder aos vídeos da pasta selecionada",
                                error.message,
                            )
                        }
                    }
                }.start()
            } catch (error: Throwable) {
                result?.error(
                    "PERMISSION_ERROR",
                    "Não foi possível aceder à pasta",
                    error.message,
                )
            }
            return
        }

        if (requestCode == requestDirectory) {
            val result = pendingDirectoryResult
            pendingDirectoryResult = null
            val uri = data?.data
            if (resultCode != Activity.RESULT_OK || uri == null || data == null) {
                result?.success(null)
                return
            }
            try {
                if (!tryTakePersistablePermission(uri, data, writeAccess = true)) {
                    result?.error(
                        "PERMISSION_ERROR",
                        "O Android não permitiu manter acesso de gravação a esta pasta. Escolha outra pasta pelo seletor do dispositivo.",
                        null,
                    )
                    return
                }
                getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                    .edit()
                    .putString("flutter.converter_output_directory", uri.toString())
                    .apply()
                result?.success(uri.toString())
            } catch (error: Throwable) {
                result?.error("PERMISSION_ERROR", "Não foi possível guardar acesso à pasta", error.message)
            }
            return
        }

        super.onActivityResult(requestCode, resultCode, data)
    }
}
