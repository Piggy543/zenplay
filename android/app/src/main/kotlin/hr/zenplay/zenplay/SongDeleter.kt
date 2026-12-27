package hr.zenplay.zenplay

import android.app.Activity
import android.content.ContentUris
import android.os.Build
import android.provider.MediaStore
import io.flutter.plugin.common.MethodChannel

/** Trajno briše datoteku pjesme. Android to traži potvrditi i sam je obriše. */
class SongDeleter(private val activity: Activity) {
    /** Javlja `true` kad je datoteka obrisana, a `false` ako korisnik odbije. */
    fun delete(id: Long, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            result.error("unsupported", null, null)
            return
        }
        // Prethodni upit je prekinut; Dart ne smije ostati čekati.
        waiting?.success(false)
        waiting = null
        val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
        try {
            val question = MediaStore.createDeleteRequest(activity.contentResolver, listOf(uri))
            activity.startIntentSenderForResult(
                question.intentSender, REQUEST_CODE, null, 0, 0, 0,
            )
            waiting = result
        } catch (error: Exception) {
            result.error("delete_failed", error.message, null)
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int) {
        if (requestCode != REQUEST_CODE) return
        waiting?.success(resultCode == Activity.RESULT_OK)
        waiting = null
    }

    private companion object {
        const val REQUEST_CODE = 7305

        /** Zajedničko, jer Android može ponovno izraditi ekran dok čeka potvrdu. */
        var waiting: MethodChannel.Result? = null
    }
}
