package com.dailymotion.training.daily_motion

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.app.Activity
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import android.content.pm.ApplicationInfo
import java.util.UUID
import java.io.File

class MainActivity : FlutterActivity() {
    private var pendingExport: Pair<ByteArray, MethodChannel.Result>? = null
    private val exportRequest = 8341

    @Deprecated("FlutterActivity delivers document picker results through this method.")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != exportRequest) return
        val (bytes, reply) = pendingExport ?: return
        val destination = data?.data
        if (resultCode != Activity.RESULT_OK || destination == null) {
            pendingExport = null
            reply.success(false)
            return
        }
        Thread {
            try {
                val stream = contentResolver.openOutputStream(destination, "wt")
                    ?: throw java.io.IOException("Document unavailable")
                stream.use { it.write(bytes) }
                runOnUiThread {
                    pendingExport = null
                    reply.success(true)
                }
            } catch (_: Exception) {
                runOnUiThread {
                    pendingExport = null
                    reply.error("export_write_failed", "Export could not be saved", null)
                }
            }
        }.start()
    }

    private val processContinuity = "process:" + UUID.randomUUID().toString()
    private val installationContinuity by lazy {
        try {
            val file = File(noBackupFilesDir, "timer-installation")
            if (file.exists()) UUID.fromString(file.readText().trim()).toString() else {
                UUID.randomUUID().toString().also { file.writeText(it) }
            }
        } catch (_: Exception) { processContinuity }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "daily_motion/privacy_export")
            .setMethodCallHandler { call, reply ->
                if (call.method != "save") {
                    reply.notImplemented()
                } else {
                    val bytes = call.arguments as? ByteArray
                    if (bytes == null || bytes.isEmpty() || pendingExport != null) {
                        reply.error("export_unavailable", "Export unavailable", null)
                    } else {
                        pendingExport = Pair(bytes, reply)
                        try {
                            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "application/json"
                                putExtra(Intent.EXTRA_TITLE, "Daily Motion Training.json")
                            }
                            startActivityForResult(intent, exportRequest)
                        } catch (_: Exception) {
                            pendingExport = null
                            reply.error("export_unavailable", "Export unavailable", null)
                        }
                    }
                }
            }
        val continuity = installationContinuity // Resolve storage before any set-save call.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "daily_motion/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "clock" -> {
                        val boot = Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT, -1)
                        result.success(mapOf(
                            "wall_ms" to System.currentTimeMillis(),
                            "elapsed_us" to SystemClock.elapsedRealtimeNanos() / 1000,
                            "continuity_id" to if (boot >= 0) "android:$continuity:$boot" else processContinuity
                        ))
                    }
                    "device" -> {
                        val emulator = Build.FINGERPRINT.startsWith("generic") ||
                            Build.FINGERPRINT.contains("emulator") || Build.MODEL.contains("Emulator") ||
                            Build.MODEL.contains("sdk_gphone") || Build.PRODUCT.contains("sdk") ||
                            Build.HARDWARE in listOf("goldfish", "ranchu")
                        result.success(mapOf(
                            "platform" to "android", "model" to Build.MODEL,
                            "application_id" to packageName,
                            "os" to Build.VERSION.RELEASE, "api" to Build.VERSION.SDK_INT,
                            "physical" to !emulator, "source" to "android-native",
                            "backup_allowed" to (applicationInfo.flags and ApplicationInfo.FLAG_ALLOW_BACKUP != 0)
                        ))
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
