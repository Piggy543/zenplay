package hr.zenplay.zenplay

import android.app.AlarmManager
import android.app.AutomaticZenRule
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.service.notification.Condition
import android.service.notification.ZenPolicy
import android.util.Log
import androidx.annotation.RequiresApi

/**
 * Utišava zvukove drugih aplikacija dok ZenPlay svira.
 *
 * Koristi vlastito pravilo načina "Ne ometaj" umjesto mijenjanja zajedničke postavke. Android tako
 * sam pamti što je bilo uključeno prije sviranja: gašenje pravila vraća točno to stanje.
 *
 * Pravilo ostaje uključeno i ako aplikacija nestane, pa ga tada gasi [QuietModeReceiver].
 */
object QuietMode {
    val isSupported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q

    /** Živi samo u memoriji: nakon rušenja je `false`, pa se zna da nitko ne svira. */
    private var wanted = false

    fun hasAccess(context: Context) = notifications(context).isNotificationPolicyAccessGranted

    fun setActive(context: Context, active: Boolean) {
        if (!isSupported) return
        wanted = active && hasAccess(context)
        if (wanted) {
            // Prvo čuvar, pa tek onda tišina.
            scheduleCheck(context)
            setRule(context, true)
        } else {
            release(context)
        }
    }

    /** Vraća zvukove ako je pravilo ostalo uključeno, a ništa ne svira. */
    fun check(context: Context) {
        if (!isSupported) return
        if (wanted) scheduleCheck(context) else release(context)
    }

    private fun release(context: Context) {
        if (setRule(context, false)) {
            alarms(context).cancel(checkIntent(context))
        } else {
            scheduleCheck(context)
        }
    }

    /** `false` ako promjena nije uspjela, pa je treba pokušati ponovno. */
    private fun setRule(context: Context, active: Boolean): Boolean {
        // Bez dopuštenja Android sam uklanja pravila aplikacije.
        if (!isSupported || !hasAccess(context)) return true
        return try {
            val manager = notifications(context)
            val id = manager.automaticZenRules.keys.firstOrNull()
            when {
                id != null -> manager.setAutomaticZenRuleState(id, condition(active))
                active -> {
                    val newId = manager.addAutomaticZenRule(newRule(context))
                    manager.setAutomaticZenRuleState(newId, condition(true))
                }
            }
            true
        } catch (error: RuntimeException) {
            Log.w("ZenPlay", "Način Ne ometaj nije promijenjen", error)
            false
        }
    }

    @RequiresApi(Build.VERSION_CODES.Q)
    @Suppress("DEPRECATION") // Zamjena postoji tek od Androida 15.
    private fun newRule(context: Context) =
        AutomaticZenRule(
            "ZenPlay",
            null,
            ComponentName(context, MainActivity::class.java),
            CONDITION_ID,
            ZenPolicy
                .Builder()
                .disallowAllSounds()
                .allowMedia(true)
                .allowAlarms(true)
                .allowCalls(ZenPolicy.PEOPLE_TYPE_ANYONE)
                .allowRepeatCallers(true)
                // Obavijesti se i dalje vide, samo su nečujne.
                .showAllVisualEffects()
                .build(),
            NotificationManager.INTERRUPTION_FILTER_PRIORITY,
            true,
        )

    @RequiresApi(Build.VERSION_CODES.Q)
    private fun condition(active: Boolean) =
        Condition(
            CONDITION_ID,
            "ZenPlay",
            if (active) Condition.STATE_TRUE else Condition.STATE_FALSE,
        )

    private fun scheduleCheck(context: Context) {
        alarms(context).setAndAllowWhileIdle(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + CHECK_INTERVAL_MS,
            checkIntent(context),
        )
    }

    private fun checkIntent(context: Context) =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, QuietModeReceiver::class.java),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

    private fun notifications(context: Context) =
        context.getSystemService(NotificationManager::class.java)

    private fun alarms(context: Context) = context.getSystemService(AlarmManager::class.java)

    private val CONDITION_ID: Uri = Uri.parse("condition://hr.zenplay.app/svira")
    private const val CHECK_INTERVAL_MS = 2 * 60 * 1000L
}

/** Budi se povremeno tijekom sviranja, nakon ponovnog pokretanja mobitela i nakon nadogradnje. */
class QuietModeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        QuietMode.check(context.applicationContext)
    }
}
