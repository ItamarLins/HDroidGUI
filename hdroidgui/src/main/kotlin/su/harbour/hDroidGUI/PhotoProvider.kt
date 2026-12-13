package su.harbour.hDroidGUI

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import java.io.File
import java.io.FileNotFoundException

/** Exposes only the temporary JPEG that the host shares with the camera intent. */
class PhotoProvider : ContentProvider() {
    override fun onCreate() = true
    override fun getType(uri: Uri) = "image/jpeg"

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        val file = file(uri)
        val flags = if (mode == "r") ParcelFileDescriptor.MODE_READ_ONLY
            else if (mode in setOf("w", "wt", "rw", "rwt")) ParcelFileDescriptor.parseMode(mode)
            else throw FileNotFoundException("Unsupported mode")
        return ParcelFileDescriptor.open(file, flags)
    }

    override fun query(uri: Uri, projection: Array<out String>?, selection: String?,
                       selectionArgs: Array<out String>?, sortOrder: String?): Cursor {
        val file = file(uri)
        val fields = projection ?: arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE)
        return MatrixCursor(fields).apply {
            addRow(fields.map { column ->
                when (column) {
                    OpenableColumns.DISPLAY_NAME -> file.name
                    OpenableColumns.SIZE -> file.length()
                    else -> null
                }
            })
        }
    }

    private fun file(uri: Uri): File {
        val name = uri.pathSegments.singleOrNull()
            ?.takeIf { it.matches(Regex("capture[0-9]+\\.jpg")) } ?: throw FileNotFoundException()
        val host = context ?: throw FileNotFoundException()
        return File(photoDirectory(host), name).takeIf(File::isFile) ?: throw FileNotFoundException()
    }

    override fun insert(uri: Uri, values: ContentValues?): Uri? = throw UnsupportedOperationException()
    override fun update(uri: Uri, values: ContentValues?, selection: String?, selectionArgs: Array<out String>?): Int =
        throw UnsupportedOperationException()
    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int =
        throw UnsupportedOperationException()

    internal companion object {
        fun photoDirectory(context: Context) = File(context.cacheDir, "hdroid-camera")
        fun uri(context: Context, file: File): Uri = Uri.Builder().scheme("content")
            .authority(context.packageName + ".hdroidgui.photos").appendPath(file.name).build()
    }
}
