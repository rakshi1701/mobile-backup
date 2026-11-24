package dev.rakshith.phonebackup

import android.content.ContentResolver
import android.content.ContentUris
import android.net.Uri
import android.os.Environment
import android.provider.MediaStore
import java.io.File
import java.io.FileInputStream
import java.io.IOException
import java.io.InputStream

/**
 * The only class that touches source files. READ ONLY: it must never gain a
 * method that writes, renames or deletes.
 */
class SourceReader(private val resolver: ContentResolver) {
    class Media(val uri: Uri, val path: String, val name: String, val size: Long)
    class Scan(var files: Long = 0, var bytes: Long = 0, val unreadable: MutableList<String> = mutableListOf())

    private val root: File = Environment.getExternalStorageDirectory()

    /** Everything on shared storage except Android/data and Android/obb, which apps cannot read. */
    fun scanPaths(onProgress: (Long) -> Unit): Scan {
        val scan = Scan()
        val skip = setOf(File(root, "Android/data"), File(root, "Android/obb"))
        val pending = ArrayDeque(listOf(root))
        while (pending.isNotEmpty()) {
            val dir = pending.removeLast()
            val children = dir.listFiles()
            if (children == null) {
                scan.unreadable.add(dir.path)
                continue
            }
            for (f in children) {
                if (f in skip) continue
                if (f.isDirectory) {
                    pending.addLast(f)
                    continue
                }
                try {
                    FileInputStream(f).use { }
                    scan.files++
                    scan.bytes += f.length()
                    if (scan.files % 200 == 0L) onProgress(scan.files)
                } catch (e: IOException) {
                    scan.unreadable.add(f.path)
                }
            }
        }
        return scan
    }

    fun images() = query(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, MediaStore.MediaColumns.DATE_ADDED)
    fun videos() = query(MediaStore.Video.Media.EXTERNAL_CONTENT_URI, MediaStore.MediaColumns.SIZE)
    fun audio() = query(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, MediaStore.MediaColumns.SIZE)

    private fun query(collection: Uri, sortDescBy: String): List<Media> {
        val columns = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.DATA,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.MediaColumns.SIZE,
        )
        val cursor = resolver.query(collection, columns, null, null, "$sortDescBy DESC")
            ?: throw IOException("MediaStore returned no cursor for $collection")
        return cursor.use { c ->
            buildList {
                while (c.moveToNext()) {
                    val path = c.getString(1) ?: continue
                    add(Media(
                        ContentUris.withAppendedId(collection, c.getLong(0)),
                        path, c.getString(2) ?: File(path).name, c.getLong(3),
                    ))
                }
            }
        }
    }

    fun openPath(path: String): InputStream = FileInputStream(path)
    fun size(path: String): Long = File(path).length()
    fun modifiedMs(path: String): Long = File(path).lastModified()

    fun openMediaStore(uri: Uri): InputStream =
        resolver.openInputStream(uri) ?: throw IOException("Cannot open $uri")

    /** Unredacted bytes; throws without ACCESS_MEDIA_LOCATION. */
    fun openOriginal(uri: Uri): InputStream = openMediaStore(MediaStore.setRequireOriginal(uri))
}
