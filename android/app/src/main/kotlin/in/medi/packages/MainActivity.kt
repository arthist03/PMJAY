package `in`.medi.packages

import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "in.medi.packages/security"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getInstallerPackage" -> {
                    try {
                        val installer: String? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                            // API 30+: use modern API that returns reliable results
                            val sourceInfo = packageManager.getInstallSourceInfo(packageName)
                            sourceInfo.installingPackageName
                        } else {
                            // Legacy fallback for older devices
                            @Suppress("DEPRECATION")
                            packageManager.getInstallerPackageName(packageName)
                        }
                        result.success(installer ?: "unknown")
                    } catch (e: Exception) {
                        result.success("unknown")
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
