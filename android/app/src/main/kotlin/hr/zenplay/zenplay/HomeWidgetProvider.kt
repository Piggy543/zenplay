package hr.zenplay.zenplay

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.os.Bundle

/** Widget na početnom zaslonu i dodiri na njegove gumbe. */
class HomeWidgetProvider : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        val command = HomeWidget.commandOf(intent) ?: return super.onReceive(context, intent)
        val pending = goAsync()
        HomeWidgetChannel.send(context.applicationContext, command) { pending.finish() }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        HomeWidget.render(context.applicationContext)

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) = HomeWidget.render(context.applicationContext)
}
