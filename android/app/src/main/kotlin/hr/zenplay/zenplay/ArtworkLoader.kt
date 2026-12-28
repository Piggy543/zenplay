package hr.zenplay.zenplay

import android.content.ContentUris
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Shader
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

    /** Slika za widget, kvadratna i zaobljena kao u aplikaciji; `null` ako je nema. */
    fun loadRounded(id: Long, size: Int, onLoaded: (Bitmap?) -> Unit) {
        workers.execute {
            val image =
                runCatching {
                    read(id, size)
                        ?.let { BitmapFactory.decodeByteArray(it, 0, it.size) }
                        ?.let { rounded(it, size) }
                }.getOrNull()
            mainThread.post { onLoaded(image) }
        }
    }

    private fun rounded(source: Bitmap, size: Int): Bitmap {
        val scale = size.toFloat() / minOf(source.width, source.height)
        val placement = Matrix()
        placement.setScale(scale, scale)
        placement.postTranslate((size - source.width * scale) / 2, (size - source.height * scale) / 2)
        val shader = BitmapShader(source, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP)
        shader.setLocalMatrix(placement)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        paint.shader = shader
        val image = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val edge = size.toFloat()
        Canvas(image).drawRoundRect(0f, 0f, edge, edge, edge / 4, edge / 4, paint)
        return image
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
