package hr.zenplay.zenplay

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.text.Collator
import kotlin.concurrent.thread

/** Popis pjesama iz Androidove medijske baze i dopuštenje za njezino čitanje. */
class SongLibraryChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    private val mainThread = Handler(Looper.getMainLooper())
    private val artwork = ArtworkLoader(activity.applicationContext)
    private val renamer = SongRenamer(activity)
    private val deleter = SongDeleter(activity)
    private var pendingPermission: MethodChannel.Result? = null

    init {
        MethodChannel(messenger, "hr.zenplay/songs").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasPermission" -> result.success(hasPermission())
            "requestPermission" -> requestPermission(result)
            "openSettings" -> {
                activity.startActivity(
                    Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", activity.packageName, null),
                    ),
                )
                result.success(null)
            }
            "songs" -> querySongs(activity.applicationContext, result)
            "artwork" ->
                artwork.load(
                    call.argument<Number>("id")!!.toLong(),
                    call.argument<Int>("size")!!,
                    result,
                )
            "rename" ->
                renamer.rename(
                    call.argument<Number>("id")!!.toLong(),
                    call.argument<String>("name")!!,
                    result,
                )
            "delete" -> deleter.delete(call.argument<Number>("id")!!.toLong(), result)
            else -> result.notImplemented()
        }
    }

    private val permission =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            Manifest.permission.READ_MEDIA_AUDIO
        } else {
            Manifest.permission.READ_EXTERNAL_STORAGE
        }

    private fun hasPermission() =
        activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED

    private fun requestPermission(result: MethodChannel.Result) {
        if (hasPermission()) {
            result.success("granted")
            return
        }
        // Prethodni upit je prekinut; Dart ne smije ostati čekati.
        pendingPermission?.success("denied")
        pendingPermission = result
        activity.requestPermissions(arrayOf(permission), REQUEST_CODE)
    }

    fun onPermissionResult(requestCode: Int) {
        if (requestCode != REQUEST_CODE) return
        val result = pendingPermission ?: return
        pendingPermission = null
        result.success(
            when {
                hasPermission() -> "granted"
                // Android više ne prikazuje upit, preostaju samo postavke.
                !activity.shouldShowRequestPermissionRationale(permission) -> "blocked"
                else -> "denied"
            },
        )
    }

    fun onActivityResult(requestCode: Int, resultCode: Int) {
        renamer.onActivityResult(requestCode, resultCode)
        deleter.onActivityResult(requestCode, resultCode)
    }

    private fun querySongs(context: Context, result: MethodChannel.Result) {
        thread(name = "songs") {
            val outcome = runCatching { readSongs(context) }
            mainThread.post {
                outcome.fold(
                    { result.success(it) },
                    { result.error("query_failed", it.message, null) },
                )
            }
        }
    }

    private fun readSongs(context: Context): List<Map<String, Any?>> {
        val collection = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val columns =
            arrayOf(
                MediaStore.Audio.Media._ID,
                MediaStore.Audio.Media.TITLE,
                MediaStore.Audio.Media.ARTIST,
                MediaStore.Audio.Media.ALBUM,
                MediaStore.Audio.Media.DURATION,
                MediaStore.Audio.Media.DATE_ADDED,
            )
        val songs = mutableListOf<Map<String, Any?>>()
        context.contentResolver
            .query(
                collection,
                columns,
                "${MediaStore.Audio.Media.IS_MUSIC} != 0",
                null,
                null,
            )?.use { cursor ->
                while (cursor.moveToNext()) {
                    val id = cursor.getLong(0)
                    songs +=
                        mapOf(
                            "id" to id,
                            "uri" to ContentUris.withAppendedId(collection, id).toString(),
                            "title" to cursor.getString(1),
                            "artist" to
                                cursor.getString(2)?.takeUnless { it == MediaStore.UNKNOWN_STRING },
                            "album" to cursor.getString(3),
                            "durationMs" to cursor.getLong(4),
                            "addedAt" to cursor.getLong(5),
                        )
                }
            } ?: error("MediaStore nije dostupan")
        // Android 11 i noviji u upitu ne dopušta poredak po pravilima jezika (č nakon c).
        val collator = Collator.getInstance()
        return songs.sortedWith(compareBy(collator) { it["title"] as String? ?: "" })
    }

    private companion object {
        const val REQUEST_CODE = 7301
    }
}
