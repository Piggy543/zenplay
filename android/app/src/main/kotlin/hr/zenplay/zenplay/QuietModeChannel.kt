package hr.zenplay.zenplay

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Ne ovisi o ekranu, jer glazba svira i kad je on zatvoren. */
class QuietModeChannel(
    private val context: Context,
    engine: FlutterEngine,
) : MethodChannel.MethodCallHandler {
    init {
        MethodChannel(engine.dartExecutor.binaryMessenger, "hr.zenplay/quiet")
            .setMethodCallHandler(this)
        engine.addEngineLifecycleListener(
            object : FlutterEngine.EngineLifecycleListener {
                override fun onPreEngineRestart() = QuietMode.setActive(context, false)

                override fun onEngineWillDestroy() = QuietMode.setActive(context, false)
            },
        )
        // Tišina je mogla ostati od prošlog puta, npr. nakon prisilnog zaustavljanja.
        QuietMode.check(context)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isSupported" -> result.success(QuietMode.isSupported)
            "hasAccess" -> result.success(QuietMode.hasAccess(context))
            "openAccessSettings" -> {
                openAccessSettings()
                result.success(null)
            }
            "setActive" -> {
                QuietMode.setActive(context, call.arguments as Boolean)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun openAccessSettings() {
        val details =
            Intent(
                // Konstanta nije javna u SDK-u, zato i postoji zamjena niže.
                "android.settings.NOTIFICATION_POLICY_ACCESS_DETAIL_SETTINGS",
                Uri.fromParts("package", context.packageName, null),
            )
        try {
            context.startActivity(details.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: ActivityNotFoundException) {
            // Stariji Android nema stranicu za jednu aplikaciju, samo popis svih.
            context.startActivity(
                Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        }
    }
}
