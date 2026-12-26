package hr.zenplay.zenplay

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import java.lang.ref.WeakReference

class MainActivity : AudioServiceActivity() {
    private var songLibrary: SongLibraryChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Isti engine nastavlja raditi i kad se ekran zatvori pa ponovno otvori.
        if (flutterEngine !== quietEngine?.get()) {
            quietEngine = WeakReference(flutterEngine)
            QuietModeChannel(applicationContext, flutterEngine)
        }
        songLibrary = SongLibraryChannel(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        songLibrary?.onPermissionResult(requestCode)
    }

    private companion object {
        var quietEngine: WeakReference<FlutterEngine>? = null
    }
}
