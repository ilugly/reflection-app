package dev.local.reflection_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val repository = DraftFile(noBackupFilesDir)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(
            messenger, "dev.local.reflection_app/draft",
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
                result.error("draft_io", "Не удалось выполнить операцию с черновиком.", null)
            }
        }
    }
}
