package hr.zenplay.zenplay

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Prenosi widgetu što svira, a aplikaciji dodire na widget. */
class HomeWidgetChannel(
    private val context: Context,
    engine: FlutterEngine,
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "hr.zenplay/widget")
    private var ready = false

    /** Dodiri koji čekaju da se aplikacija pokrene. */
    private val waiting = mutableListOf<Pair<String, () -> Unit>>()

    init {
        current = this
        channel.setMethodCallHandler(this)
        engine.addEngineLifecycleListener(
            object : FlutterEngine.EngineLifecycleListener {
                override fun onPreEngineRestart() {
                    ready = false
                }

                override fun onEngineWillDestroy() {
                    if (current === this@HomeWidgetChannel) current = null
                    HomeWidget.onAppStopped(context)
                }
            },
        )
        // Ako aplikacija već radi, javit će se s "ready".
        channel.invokeMethod("attached", null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "ready" -> {
                ready = true
                waiting.toList().also { waiting.clear() }.forEach { (command, done) ->
                    invoke(command, done)
                }
                result.success(null)
            }
            "update" -> {
                HomeWidget.update(context, call)
                result.success(null)
            }
            "add" -> result.success(HomeWidget.requestAdd(context))
            else -> result.notImplemented()
        }
    }

    private fun invoke(command: String, done: () -> Unit) {
        channel.invokeMethod(
            command,
            null,
            object : MethodChannel.Result {
                override fun success(result: Any?) = done()

                override fun error(code: String, message: String?, details: Any?) = done()

                override fun notImplemented() = done()
            },
        )
    }

    companion object {
        /** Android prijemniku daje najviše 10 sekundi. */
        private const val LONGEST_WAIT_MS = 8000L

        private var current: HomeWidgetChannel? = null

        /** Aplikacija radi, pa je spremljeno stanje sviranja točno. */
        val isAttached get() = current != null

        /** Izvršava naredbu, a po potrebi prije toga pokrene aplikaciju bez ekrana. */
        fun send(context: Context, command: String, onDone: () -> Unit = {}) {
            var finished = false
            val done = {
                if (!finished) {
                    finished = true
                    onDone()
                }
            }
            EngineChannels.attach(context, AudioServicePlugin.getFlutterEngine(context))
            val channel = current ?: return done()
            if (channel.ready) channel.invoke(command, done) else channel.waiting += command to done
            Handler(Looper.getMainLooper()).postDelayed(done, LONGEST_WAIT_MS)
        }
    }
}
