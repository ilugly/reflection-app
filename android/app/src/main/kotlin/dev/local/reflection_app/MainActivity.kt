package dev.local.reflection_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        registerStorage(flutterEngine, "draft", DraftFile(noBackupFilesDir))
        registerStorage(flutterEngine, "practice_plan", DraftFile(noBackupFilesDir, "program"))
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
