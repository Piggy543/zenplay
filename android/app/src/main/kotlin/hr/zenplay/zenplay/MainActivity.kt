package hr.zenplay.zenplay

import android.content.Intent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import java.lang.ref.WeakReference

class MainActivity : AudioServiceActivity() {
    private var songLibrary: SongLibraryChannel? = null
    private var backup: BackupChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Isti engine nastavlja raditi i kad se ekran zatvori pa ponovno otvori.
        if (flutterEngine !== quietEngine?.get()) {
            quietEngine = WeakReference(flutterEngine)
            QuietModeChannel(applicationContext, flutterEngine)
        }
        songLibrary = SongLibraryChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        backup = BackupChannel(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        songLibrary?.onPermissionResult(requestCode)
    }

    @Deprecated("Flutter i dalje koristi ovaj način")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        songLibrary?.onActivityResult(requestCode, resultCode)
        backup?.onActivityResult(requestCode, resultCode, data)
    }

    private companion object {
        var quietEngine: WeakReference<FlutterEngine>? = null
    }
}
