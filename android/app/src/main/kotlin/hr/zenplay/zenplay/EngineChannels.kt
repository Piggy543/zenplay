package hr.zenplay.zenplay

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import java.lang.ref.WeakReference

/**
 * Kanali koji ne ovise o ekranu. Aplikaciju može pokrenuti ekran ili widget, a isti
 * engine nastavlja raditi i kad se ekran zatvori pa ponovno otvori.
 */
object EngineChannels {
    private var attached: WeakReference<FlutterEngine>? = null

    fun attach(context: Context, engine: FlutterEngine) {
        if (engine === attached?.get()) return
        attached = WeakReference(engine)
        QuietModeChannel(context, engine)
        HomeWidgetChannel(context, engine)
    }
}
