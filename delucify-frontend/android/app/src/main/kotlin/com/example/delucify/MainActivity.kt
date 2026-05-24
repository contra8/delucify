package com.example.delucify

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "delucify/share"
    private var pendingSharedPath: String? = null
    private var pendingSharedFilename: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "consumeInitialSharedPath" -> {
                        val value = pendingSharedPath
                        pendingSharedPath = null
                        result.success(value)
                    }
                    "consumeInitialSharedFilename" -> {
                        val value = pendingSharedFilename
                        pendingSharedFilename = null
                        result.success(value)
                    }
                    else -> result.notImplemented()
                }
            }

        handleShareIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleShareIntent(intent)
    }

    private fun handleShareIntent(intent: Intent?) {
        if (intent == null) return
        if (intent.action != Intent.ACTION_SEND) return

        val uri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM) ?: return
        val filename = guessFilename(uri)
        val cachedPath = copyToCache(uri, filename) ?: return

        pendingSharedPath = cachedPath
        pendingSharedFilename = filename
    }

    private fun guessFilename(uri: Uri): String {
        val base = uri.lastPathSegment?.substringAfterLast('/') ?: "audio"
        val hasExtension = base.contains('.')
        if (hasExtension) return base

        val mt = contentResolver.getType(uri)?.lowercase() ?: return "$base.ogg"

        val ext = when {
            mt.contains("audio/ogg") || mt.contains("application/ogg") || mt.contains("opus") -> "ogg"
            mt.contains("audio/mpeg") -> "mp3"
            mt.contains("audio/mp4") -> "m4a"
            mt.contains("audio/wav") -> "wav"
            mt.contains("audio/webm") -> "webm"
            else -> "ogg"
        }

        return "$base.$ext"
    }

    private fun copyToCache(uri: Uri, filename: String): String? {
        return try {
            val inStream = contentResolver.openInputStream(uri) ?: return null
            val outFile = File(cacheDir, filename)
            FileOutputStream(outFile).use { out ->
                inStream.use { input ->
                    input.copyTo(out)
                }
            }
            outFile.absolutePath
        } catch (_: Exception) {
            null
        }
    }
}
