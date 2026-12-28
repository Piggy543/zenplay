package hr.zenplay.zenplay

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.os.Build
import android.os.SystemClock
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.edit
import io.flutter.plugin.common.MethodCall

/**
 * Izgled widgeta. Zadnje stanje je spremljeno, da widget nešto prikazuje i kad
 * aplikacija ne radi, npr. nakon ponovnog pokretanja mobitela.
 */
object HomeWidget {
    const val ACTION_OPEN_TIMER = "hr.zenplay.widget.OPEN_TIMER"
    private const val COMMAND = "hr.zenplay.widget.command."
    private const val NO_SONG = Long.MIN_VALUE

    /** Najmanja visina za srednji widget i najmanja širina uz koju stane slika, u dp. */
    private const val MEDIUM_HEIGHT = 140
    private const val COVER_WIDTH = 320

    private val covers = intArrayOf(
        R.drawable.widget_cover_0,
        R.drawable.widget_cover_1,
        R.drawable.widget_cover_2,
        R.drawable.widget_cover_3,
        R.drawable.widget_cover_4,
    )

    private class Artwork(val songId: Long, val image: Bitmap?)

    /** Slika zadnje pjesme. */
    private var artwork: Artwork? = null

    private class State(
        val songId: Long,
        val title: String,
        val from: String?,
        val playing: Boolean,
        val stopAfterCurrent: Boolean,
        val progress: Int,
        /** Istek timera na satu mobitela [SystemClock.elapsedRealtime]. */
        val timerEnd: Long?,
    )

    private fun preferences(context: Context) =
        context.getSharedPreferences("home_widget", Context.MODE_PRIVATE)

    fun update(context: Context, call: MethodCall) {
        val songId = call.argument<Number>("songId")?.toLong() ?: NO_SONG
        val timer = call.argument<Number>("timerMs")?.toLong()
        preferences(context).edit {
            putLong("songId", songId)
            putString("title", call.argument("title"))
            putString("from", call.argument("from"))
            putBoolean("playing", call.argument<Boolean>("playing") == true)
            putBoolean("stop", call.argument<Boolean>("stopAfterCurrent") == true)
            putBoolean("stopAlways", call.argument<Boolean>("stopAfterEach") == true)
            putInt("progress", call.argument<Int>("progress") ?: 0)
            if (timer == null) {
                remove("timerEnd")
            } else {
                putLong("timerEnd", SystemClock.elapsedRealtime() + timer)
            }
        }
        render(context)
    }

    /** Aplikacija je ugašena: glazba ne svira, a opcije vrijede samo dok ona radi. */
    fun onAppStopped(context: Context) = render(context)

    private fun load(context: Context): State {
        val saved = preferences(context)
        val running = HomeWidgetChannel.isAttached
        return State(
            songId = saved.getLong("songId", NO_SONG),
            title = saved.getString("title", null).orEmpty(),
            from = saved.getString("from", null),
            playing = running && saved.getBoolean("playing", false),
            // Trajna postavka playliste uključi se i kad se aplikacija ponovno pokrene.
            stopAfterCurrent = saved.getBoolean(if (running) "stop" else "stopAlways", false),
            progress = saved.getInt("progress", 0),
            timerEnd = if (running && saved.contains("timerEnd")) saved.getLong("timerEnd", 0) else null,
        )
    }

    fun render(context: Context) {
        val manager = AppWidgetManager.getInstance(context) ?: return
        val ids = manager.getAppWidgetIds(ComponentName(context, HomeWidgetProvider::class.java))
        if (ids.isEmpty()) return
        val state = load(context)
        if (state.songId != NO_SONG && artwork?.songId != state.songId) loadArtwork(context, state.songId)
        for (id in ids) manager.updateAppWidget(id, views(context, state, manager, id))
    }

    /** Android pita korisnika i sam smjesti widget; `false` ako početni zaslon to ne zna. */
    fun requestAdd(context: Context): Boolean {
        val manager = AppWidgetManager.getInstance(context) ?: return false
        return manager.isRequestPinAppWidgetSupported &&
            manager.requestPinAppWidget(ComponentName(context, HomeWidgetProvider::class.java), null, null)
    }

    private fun loadArtwork(context: Context, songId: Long) {
        artwork = Artwork(songId, null)
        val size = context.resources.getDimensionPixelSize(R.dimen.widget_cover)
        ArtworkLoader(context).loadRounded(songId, size) { image ->
            if (image != null && artwork?.songId == songId) {
                artwork = Artwork(songId, image)
                render(context)
            }
        }
    }

    private fun views(context: Context, state: State, manager: AppWidgetManager, id: Int): RemoteViews {
        if (state.songId == NO_SONG) {
            return RemoteViews(context.packageName, R.layout.widget_empty).apply {
                setOnClickPendingIntent(android.R.id.background, openApp(context))
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Android sam bira izgled prema veličini, i dok se widget razvlači.
            return RemoteViews(
                buildMap {
                    for (medium in listOf(false, true)) {
                        for (cover in listOf(false, true)) {
                            val width = if (cover) COVER_WIDTH else 100
                            val height = if (medium) MEDIUM_HEIGHT else 40
                            put(
                                SizeF(width.toFloat(), height.toFloat()),
                                views(context, state, medium, cover),
                            )
                        }
                    }
                },
            )
        }
        // Uspravan zaslon: najmanja širina i najveća visina.
        val options = manager.getAppWidgetOptions(id)
        val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, COVER_WIDTH)
        val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, MEDIUM_HEIGHT)
        return views(context, state, height >= MEDIUM_HEIGHT, width >= COVER_WIDTH)
    }

    private fun views(context: Context, state: State, medium: Boolean, cover: Boolean) =
        RemoteViews(
            context.packageName,
            if (medium) R.layout.widget_medium else R.layout.widget_small,
        ).apply {
            fun show(view: Int, visible: Boolean) =
                setViewVisibility(view, if (visible) View.VISIBLE else View.GONE)

            fun command(view: Int, command: String) =
                setOnClickPendingIntent(view, send(context, command))

            setOnClickPendingIntent(android.R.id.background, openApp(context))
            setTextViewText(R.id.widget_title, state.title)

            show(R.id.widget_cover, cover)
            val image = artwork?.takeIf { it.songId == state.songId }?.image
            show(R.id.widget_note, image == null)
            show(R.id.widget_artwork, image != null)
            if (image != null) setImageViewBitmap(R.id.widget_artwork, image)
            // Ista boja kao u aplikaciji (cover.dart).
            setInt(
                R.id.widget_cover,
                "setBackgroundResource",
                covers[Math.floorMod(state.songId, covers.size.toLong()).toInt()],
            )

            setImageViewResource(
                R.id.widget_play,
                if (state.playing) R.drawable.widget_pause else R.drawable.widget_play,
            )
            setContentDescription(
                R.id.widget_play,
                context.getString(if (state.playing) R.string.widget_pause else R.string.widget_play),
            )
            command(R.id.widget_play, "toggle")

            // Boje se mijenjaju s temom samo kad su zapisane u izgledu, pa svako
            // stanje gumba ima svoj element.
            val playOnly = medium && !state.playing && !state.stopAfterCurrent
            show(R.id.widget_stop_on, state.stopAfterCurrent)
            show(R.id.widget_stop_off, !state.stopAfterCurrent && !playOnly)
            command(R.id.widget_stop_on, "stopOff")
            command(R.id.widget_stop_off, "stopOn")

            // Na pauzi mobitel smije zaspati, pa bi odbrojavanje moglo otići ispod nule.
            val countdown = state.timerEnd.takeIf { state.playing }
            val stopText = !medium && state.stopAfterCurrent
            show(R.id.widget_countdown, countdown != null && !stopText)
            show(R.id.widget_from, countdown == null && !stopText)
            setTextViewText(R.id.widget_from, state.from ?: context.getString(R.string.widget_all_songs))
            if (countdown != null) {
                setChronometer(
                    R.id.widget_countdown,
                    countdown,
                    context.getString(R.string.widget_stops_in),
                    true,
                )
            }

            if (medium) {
                show(R.id.widget_play_only, playOnly)
                command(R.id.widget_play_only, "playOnlyThis")
                command(R.id.widget_previous, "previous")
                command(R.id.widget_next, "next")
                setProgressBar(R.id.widget_progress, 1000, state.progress, false)
                show(R.id.widget_timer_on, countdown != null)
                show(R.id.widget_timer_off, countdown == null)
                setOnClickPendingIntent(R.id.widget_timer_on, openTimer(context))
                setOnClickPendingIntent(R.id.widget_timer_off, openTimer(context))
            } else {
                show(R.id.widget_stops, stopText)
            }
        }

    fun commandOf(intent: Intent): String? =
        intent.action?.takeIf { it.startsWith(COMMAND) }?.removePrefix(COMMAND)

    private const val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

    private fun send(context: Context, command: String): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, HomeWidgetProvider::class.java)
                .setAction(COMMAND + command)
                .addFlags(Intent.FLAG_RECEIVER_FOREGROUND),
            FLAGS,
        )

    /** Isto kao dodir na ikonu aplikacije. */
    private fun openApp(context: Context): PendingIntent =
        PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java)
                .setAction(Intent.ACTION_MAIN)
                .addCategory(Intent.CATEGORY_LAUNCHER)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            FLAGS,
        )

    private fun openTimer(context: Context): PendingIntent =
        PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java)
                .setAction(ACTION_OPEN_TIMER)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            FLAGS,
        )
}
