package dev.local.reflection_app

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : FlutterActivity() {
    private var reminderPermission: MethodChannel.Result? = null

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, results: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, results)
        if (requestCode == 21) {
            reminderPermission?.success(PracticeReminder.allowed(this))
            reminderPermission = null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        registerStorage(flutterEngine, "draft", DraftFile(noBackupFilesDir))
        registerStorage(flutterEngine, "practice_plan", DraftFile(noBackupFilesDir, "program"))
        registerStorage(flutterEngine, "emotions", DraftFile(noBackupFilesDir, "emotions"))
        registerStorage(flutterEngine, "self_care", DraftFile(noBackupFilesDir, "self_care"))
        registerStorage(flutterEngine, "preferences", DraftFile(noBackupFilesDir, "preferences"))
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.local.reflection_app/practice_reminders")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "permission" -> {
                        if (Build.VERSION.SDK_INT >= 33 &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                            PackageManager.PERMISSION_GRANTED && reminderPermission == null
                        ) {
                            reminderPermission = result
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 21)
                        } else {
                            result.success(PracticeReminder.allowed(this))
                        }
                    }
                    "sync" -> {
                        try {
                            PracticeReminder.sync(this, call.argument("date"), call.argument("minutes"))
                            result.success(null)
                        } catch (_: Exception) {
                            result.error("reminder_io", "Не удалось обновить напоминание.", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun registerStorage(flutterEngine: FlutterEngine, channel: String, repository: DraftFile) {
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(
            messenger, "dev.local.reflection_app/$channel",
            StandardMethodCodec.INSTANCE, messenger.makeBackgroundTaskQueue()
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "read" -> result.success(repository.read())
                    "write" -> {
                        repository.write(call.arguments as String)
                        result.success(null)
                    }
                    "clear" -> {
                        repository.clear()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (_: Exception) {
                result.error("local_storage_io", "Не удалось выполнить операцию с хранилищем.", null)
            }
        }
    }
}
