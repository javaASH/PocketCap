package `in`.pocketcap.pocketcap

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Hosts Flutter and answers the app's questions about payment-capture permissions. */
class MainActivity : FlutterActivity() {
    private var pendingSms: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pocketcap/capture").setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> result.success(mapOf("sms" to smsGranted(), "notifications" to listenerEnabled()))
                "requestSms" -> if (smsGranted()) {
                    result.success(true)
                } else {
                    pendingSms?.success(false) // only one request at a time
                    pendingSms = result
                    requestPermissions(arrayOf(Manifest.permission.RECEIVE_SMS), SMS_REQUEST)
                }
                "openNotificationAccess" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == SMS_REQUEST) {
            pendingSms?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            pendingSms = null
        }
    }

    private fun smsGranted() = checkSelfPermission(Manifest.permission.RECEIVE_SMS) == PackageManager.PERMISSION_GRANTED

    private fun listenerEnabled() =
        Settings.Secure.getString(contentResolver, "enabled_notification_listeners")?.contains(packageName) == true

    private companion object {
        const val SMS_REQUEST = 4201
    }
}
