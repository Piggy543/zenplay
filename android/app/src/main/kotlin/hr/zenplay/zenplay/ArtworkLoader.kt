package hr.zenplay.zenplay

import android.content.ContentUris
import android.content.Context
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Size
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

/** Čita sliku albuma zapisanu u pjesmi ili spremljenu uz nju. */
class ArtworkLoader(private val context: Context) {
    private val mainThread = Handler(Looper.getMainLooper())

    /** Javlja sliku kao JPEG ili PNG, a `null` ako je pjesma nema. */
    fun load(id: Long, size: Int, result: MethodChannel.Result) {
        workers.execute {
            // Android nepostojeću sliku javlja greškom.
            val image = runCatching { read(id, size) }.getOrNull()
            mainThread.post { result.success(image) }
        }
    }

    private fun read(id: Long, size: Int): ByteArray? {
        val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val retriever = MediaMetadataRetriever()
            try {
                retriever.setDataSource(context, uri)
                return retriever.embeddedPicture
            } finally {
                retriever.release()
            }
        }
        val bitmap = context.contentResolver.loadThumbnail(uri, Size(size, size), null)
        val bytes = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, 90, bytes)
        bitmap.recycle()
        return bytes.toByteArray()
    }

    private companion object {
        /** Pri brzom listanju slike čekaju red, da ne uspore sviranje. */
        val workers = Executors.newFixedThreadPool(2)
    }
}
