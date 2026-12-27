package hr.zenplay.zenplay

import android.app.Activity
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

/**
 * Mijenja naziv datoteke pjesme. Android za tuđe datoteke svaki put traži
 * potvrdu korisnika. Zapis u samoj pjesmi (naslov, izvođač) ostaje isti.
 */
class SongRenamer(private val activity: Activity) {
    private class Request(
        val uri: Uri,
        val name: String,
        val result: MethodChannel.Result,
    )

    private val mainThread = Handler(Looper.getMainLooper())

    /** Javlja `true` kad je gotovo, a `false` ako korisnik odbije. */
    fun rename(id: Long, name: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            result.error("unsupported", null, null)
            return
        }
        val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
        // Prethodni upit je prekinut; Dart ne smije ostati čekati.
        waiting?.result?.success(false)
        waiting = null
        inBackground(result) {
            val old = fileOf(activity, uri)
            val target = targetOf(old, name)
            if (target == old) return@inBackground { result.success(true) }
            if (isTaken(old, target)) return@inBackground { result.error("exists", null, null) }
            val question = MediaStore.createWriteRequest(activity.contentResolver, listOf(uri))
            return@inBackground {
                waiting = Request(uri, name, result)
                activity.startIntentSenderForResult(
                    question.intentSender, REQUEST_CODE, null, 0, 0, 0,
                )
            }
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int) {
        if (requestCode != REQUEST_CODE || Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return
        val request = waiting ?: return
        waiting = null
        if (resultCode != Activity.RESULT_OK) {
            request.result.success(false)
            return
        }
        inBackground(request.result) {
            val renamed = apply(activity.applicationContext, request)
            // Popis se čita tek kad Android osvježi podatke o datoteci.
            MediaScannerConnection.scanFile(
                activity.applicationContext, arrayOf(renamed.path), null,
            ) { _, _ -> mainThread.post { request.result.success(true) } }
            return@inBackground {}
        }
    }

    @RequiresApi(Build.VERSION_CODES.R)
    private fun apply(context: Context, request: Request): File {
        val target = targetOf(fileOf(context, request.uri), request.name)
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, target.name)
        }
        check(context.contentResolver.update(request.uri, values, null, null) == 1) {
            "Datoteka nije preimenovana"
        }
        return fileOf(context, request.uri)
    }

    /** [work] radi u pozadini, a ono što vrati izvrši se na glavnoj niti. */
    private fun inBackground(result: MethodChannel.Result, work: () -> (() -> Unit)) {
        thread(name = "rename") {
            val outcome = runCatching(work)
            mainThread.post {
                runCatching { outcome.getOrThrow()() }
                    .onFailure { result.error("rename_failed", it.message, null) }
            }
        }
    }

    private fun fileOf(context: Context, uri: Uri): File =
        context.contentResolver
            .query(uri, arrayOf(MediaStore.MediaColumns.DATA), null, null, null)
            ?.use { if (it.moveToFirst()) File(it.getString(0)) else null }
            ?: error("Pjesme više nema na mobitelu")

    /** Nastavak (npr. .mp3) ostaje, a znakovi koje datoteka ne smije imati se zamijene. */
    private fun targetOf(old: File, name: String): File {
        val base = name.replace(Regex("""[\\/:*?"<>|\p{Cntrl}]"""), "_").trimStart('.').trim()
        val extension = old.extension
        return File(old.parentFile, if (extension.isEmpty()) base else "$base.$extension")
    }

    /** Memorija mobitela ne razlikuje velika i mala slova. */
    private fun isTaken(old: File, target: File) =
        !target.name.equals(old.name, ignoreCase = true) && target.exists()

    private companion object {
        const val REQUEST_CODE = 7302

        /** Zajedničko, jer Android može ponovno izraditi ekran dok čeka potvrdu. */
        var waiting: Request? = null
    }
}
