package tr.com.onlinepdks.mobile

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// local_auth (biyometrik kilit) FragmentActivity gerektirir
class MainActivity : FlutterFragmentActivity() {
    private val DEVICE_CHANNEL = "com.pdks.mobile/device"
    private val SECURITY_CHANNEL = "com.pdks.mobile/security"

    private fun isPackageEnabled(name: String): Boolean = try {
        packageManager.getApplicationInfo(name, 0).enabled
    } catch (e: Exception) {
        false
    }

    private fun appDetailsIntent(): Intent =
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))

    private fun openSettings(intent: Intent): Boolean = try {
        startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (e: Exception) {
        false
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getAndroidId" -> {
                    val androidId = Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID)
                    result.success(androidId)
                }
                // Google Play Hizmetleri kurulu ve etkin mi? (yurt dışı sürüm / özel ROM kontrolü)
                "isGmsAvailable" -> result.success(isPackageEnabled("com.google.android.gms"))
                // Pil optimizasyonu listesi: kullanıcı uygulamayı "kısıtlama yok" yapabilir
                "openBatterySettings" -> result.success(
                    openSettings(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        || openSettings(appDetailsIntent())
                )
                "openAppSettings" -> result.success(openSettings(appDetailsIntent()))
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURITY_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "setSecureWindow") {
                val enabled = call.argument<Boolean>("enabled") ?: false
                if (enabled) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}
