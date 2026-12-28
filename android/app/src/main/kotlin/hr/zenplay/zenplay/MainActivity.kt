package hr.zenplay.zenplay

import android.content.Intent
import android.os.Bundle
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : AudioServiceActivity() {
    private var songLibrary: SongLibraryChannel? = null
    private var backup: BackupChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        EngineChannels.attach(applicationContext, flutterEngine)
        songLibrary = SongLibraryChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        backup = BackupChannel(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Nakon okretanja ekrana i otvaranja iz nedavnih stiže isti, stari zahtjev.
        val old = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (savedInstanceState == null && !old) openFromWidget(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        openFromWidget(intent)
    }

    private fun openFromWidget(intent: Intent) {
        if (intent.action == HomeWidget.ACTION_OPEN_TIMER) {
            HomeWidgetChannel.send(applicationContext, "openTimer")
        }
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
}
