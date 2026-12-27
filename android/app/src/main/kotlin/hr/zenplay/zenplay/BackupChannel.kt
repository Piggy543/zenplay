package hr.zenplay.zenplay

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/** Sprema i čita tekstnu datoteku koju korisnik odabere u Androidovu izborniku. */
class BackupChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private class Request(val code: Int, val content: String?, val result: MethodChannel.Result)

    init {
        MethodChannel(messenger, "hr.zenplay/backup").setMethodCallHandler { call, result ->
            when (call.method) {
                "save" ->
                    ask(
                        Request(SAVE_CODE, call.argument<String>("content")!!, result),
                        Intent(Intent.ACTION_CREATE_DOCUMENT)
                            .setType("application/json")
                            .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name")!!),
                    )
                // Neke aplikacije .json ne prijavljuju kao JSON, pa se nude sve datoteke.
                "open" -> ask(
                    Request(OPEN_CODE, null, result),
                    Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*"),
                )
                else -> result.notImplemented()
            }
        }
    }

    private fun ask(request: Request, intent: Intent) {
        // Prethodni upit je prekinut; Dart ne smije ostati čekati.
        waiting?.result?.success(null)
        waiting = request
        try {
            activity.startActivityForResult(
                intent.addCategory(Intent.CATEGORY_OPENABLE),
                request.code,
            )
        } catch (error: ActivityNotFoundException) {
            waiting = null
            request.result.error("backup_failed", error.message, null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        val request = waiting?.takeIf { it.code == requestCode } ?: return
        waiting = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            request.result.success(null)
            return
        }
        thread(name = "backup") {
            val outcome = runCatching {
                if (request.content == null) read(uri) else write(uri, request.content)
            }
            Handler(Looper.getMainLooper()).post {
                outcome.fold(
                    { request.result.success(it) },
                    { request.result.error("backup_failed", it.message, null) },
                )
            }
        }
    }

    private fun write(uri: Uri, content: String): String {
        // "wt" briše stari sadržaj kad se kopija sprema preko postojeće.
        checkNotNull(activity.contentResolver.openOutputStream(uri, "wt")).use {
            it.write(content.toByteArray())
        }
        return content
    }

    private fun read(uri: Uri): String {
        val bytes = checkNotNull(activity.contentResolver.openInputStream(uri)).use { input ->
            val buffer = java.io.ByteArrayOutputStream()
            val chunk = ByteArray(64 * 1024)
            while (true) {
                val count = input.read(chunk)
                if (count < 0) break
                buffer.write(chunk, 0, count)
                check(buffer.size() <= MAX_BYTES) { "Datoteka je prevelika" }
            }
            buffer.toByteArray()
        }
        return String(bytes)
    }

    private companion object {
        const val SAVE_CODE = 7303
        const val OPEN_CODE = 7304
        const val MAX_BYTES = 20 * 1024 * 1024

        /** Zajedničko, jer Android može ponovno izraditi ekran dok je izbornik otvoren. */
        var waiting: Request? = null
    }
}
