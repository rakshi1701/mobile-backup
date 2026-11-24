package dev.rakshith.phonebackup

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.DocumentsContract
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.security.MessageDigest
import java.util.concurrent.Executors

/** Sprint 0 spikes only: throwaway bridge, replaced in Sprints 1 and 2. */
class MainActivity : FlutterActivity() {
    private lateinit var channel: MethodChannel
    private val reader by lazy { SourceReader(contentResolver) }
    private val prefs by lazy { getSharedPreferences("spike", Context.MODE_PRIVATE) }
    private val worker = Executors.newSingleThreadExecutor()
    private var pendingPick: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "spike")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> background(result) { status() }
                "allFiles" -> foreground(result) {
                    startActivity(Intent(
                        Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                        Uri.parse("package:$packageName"),
                    ))
                    "Turn on access, return here, then tap Status."
                }
                "mediaPermissions" -> foreground(result) {
                    requestPermissions(mediaPermissions(), 1)
                    "Answer the prompts, then tap Status."
                }
                "scan" -> background(result) { scan() }
                "gps" -> background(result) { gps() }
                "pick" -> pick(result)
                "copy" -> background(result) { copy() }
                "verify" -> background(result) { verify() }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        worker.shutdownNow()
        super.onDestroy()
    }

    private fun foreground(result: MethodChannel.Result, block: () -> String) {
        try {
            result.success(block())
        } catch (e: Exception) {
            result.error("failed", e.toString(), null)
        }
    }

    private fun background(result: MethodChannel.Result, block: () -> String) {
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        worker.execute {
            val outcome = runCatching(block)
            runOnUiThread {
                window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                outcome.fold({ result.success(it) }, { result.error("failed", it.toString(), null) })
            }
        }
    }

    private var lastProgress = 0L
    private fun progress(text: String) {
        val now = System.currentTimeMillis()
        if (now - lastProgress < 300) return
        lastProgress = now
        runOnUiThread { channel.invokeMethod("progress", text) }
    }

    // Permissions

    private fun mediaPermissions(): Array<String> =
        (if (Build.VERSION.SDK_INT >= 33) arrayOf(
            Manifest.permission.READ_MEDIA_IMAGES,
            Manifest.permission.READ_MEDIA_VIDEO,
            Manifest.permission.READ_MEDIA_AUDIO,
        ) else arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)) + Manifest.permission.ACCESS_MEDIA_LOCATION

    private fun status() = buildString {
        appendLine("${Build.MANUFACTURER} ${Build.MODEL}, Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})")
        appendLine("All-files access: ${Environment.isExternalStorageManager()}")
        for (p in mediaPermissions()) {
            val ok = checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED
            appendLine("${p.substringAfterLast('.')}: $ok")
        }
        val tree = prefs.getString("tree", null)
        append("Destination: ${tree ?: "none"}")
        if (tree != null) {
            val held = contentResolver.persistedUriPermissions.any { it.uri.toString() == tree && it.isWritePermission }
            append("\nDestination permission held: $held")
        }
    }

    // Spike 1

    private fun scan() = buildString {
        for ((name, list) in listOf("Images" to reader.images(), "Videos" to reader.videos(), "Audio" to reader.audio())) {
            appendLine("MediaStore $name: ${list.size} files, ${mb(list.sumOf { it.size })}")
        }
        val s = reader.scanPaths { progress("Scanned $it files") }
        appendLine("Paths: ${s.files} files, ${mb(s.bytes)}, unreadable: ${s.unreadable.size}")
        s.unreadable.take(20).forEach { appendLine("  $it") }
    }

    private fun hasGps(open: () -> InputStream): Boolean =
        open().use { ExifInterface(it).getLatLong(FloatArray(2)) }

    private fun sha(open: () -> InputStream): String = open().use { input ->
        val digest = MessageDigest.getInstance("SHA-256")
        val buffer = ByteArray(1 shl 16)
        while (true) {
            val n = input.read(buffer)
            if (n < 0) break
            digest.update(buffer, 0, n)
        }
        digest.digest().joinToString("") { "%02x".format(it) }
    }

    private fun gps(): String {
        val images = reader.images().filter { it.name.endsWith(".jpg", true) || it.name.endsWith(".jpeg", true) }.take(500)
        for ((i, m) in images.withIndex()) {
            progress("Looking for a photo with GPS: ${i + 1}/${images.size}")
            val found = runCatching { hasGps { reader.openOriginal(m.uri) } }.getOrElse {
                if (it is SecurityException || it is UnsupportedOperationException) throw it
                false
            }
            if (!found) continue
            return buildString {
                appendLine(m.path)
                for ((name, open) in listOf<Pair<String, () -> InputStream>>(
                    "Original (reference)" to { reader.openOriginal(m.uri) },
                    "Path" to { reader.openPath(m.path) },
                    "MediaStore default" to { reader.openMediaStore(m.uri) },
                )) {
                    val line = runCatching { "GPS ${hasGps(open)}, sha ${sha(open).take(12)}" }.getOrElse { "ERROR $it" }
                    appendLine("$name: $line")
                }
                append("Pass: Path has GPS and the same sha as Original.")
            }
        }
        return "INCONCLUSIVE: no GPS found in the newest ${images.size} JPEGs. Take a photo with location on and retry."
    }

    // Spike 2

    private fun pick(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("busy", "Picker already open", null)
            return
        }
        pendingPick = result
        try {
            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), PICK)
        } catch (e: Exception) {
            pendingPick = null
            result.error("failed", e.toString(), null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK) return
        val result = pendingPick ?: return
        pendingPick = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success("Nothing picked")
            return
        }
        foreground(result) {
            contentResolver.takePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
            )
            prefs.edit().putString("tree", uri.toString()).apply()
            "Picked $uri"
        }
    }

    private fun copy(): String {
        val tree = Uri.parse(prefs.getString("tree", null) ?: throw IOException("Pick a destination first"))
        val video = reader.videos().firstOrNull() ?: throw IOException("No videos found")
        val size = reader.size(video.path)
        val modified = reader.modifiedMs(video.path)
        val parent = DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))
        // A unique new name each run: never opens an existing document for writing.
        val target = DocumentsContract.createDocument(
            contentResolver, parent, "application/octet-stream",
            "spike-${System.currentTimeMillis()}-${video.name}",
        ) ?: throw IOException("Could not create the destination file")
        // Forget the previous run so verify can never report on stale data.
        prefs.edit().remove("target").remove("sha").remove("size").commit()

        val start = System.nanoTime()
        var syncNs = 0L
        val fd = contentResolver.openFileDescriptor(target, "w") ?: throw IOException("Cannot open destination")
        val r = fd.use { pfd ->
            FileOutputStream(pfd.fileDescriptor).use { out ->
                val copied = reader.openPath(video.path).use { input ->
                    CopyHash.run(input, out, size) { progress("Copied ${mb(it)} of ${mb(size)}") }
                }
                val t = System.nanoTime()
                pfd.fileDescriptor.sync()
                syncNs = System.nanoTime() - t
                copied
            }
        }
        val totalNs = System.nanoTime() - start
        if (reader.size(video.path) != size || reader.modifiedMs(video.path) != modified) {
            throw IOException("Source changed during copy")
        }
        prefs.edit().putString("target", target.toString()).putString("sha", r.sha256).putLong("size", r.bytes).commit()
        return buildString {
            appendLine("${video.name}: ${mb(r.bytes)}")
            appendLine("Total, including fsync: ${rate(r.bytes, totalNs)}")
            appendLine("Read ${rate(r.bytes, r.readNs)}, hash ${rate(r.bytes, r.hashNs)}, write ${rate(r.bytes, r.writeNs)}, fsync ${syncNs / 1_000_000} ms")
            appendLine("sha ${r.sha256}")
            append("Now eject the drive, unplug, replug, then tap Verify.")
        }
    }

    private fun verify(): String {
        val target = Uri.parse(prefs.getString("target", null) ?: throw IOException("Copy something first"))
        val size = prefs.getLong("size", -1)
        val start = System.nanoTime()
        val input = contentResolver.openInputStream(target) ?: throw IOException("Cannot open the copy")
        val r = input.use { CopyHash.run(it, null, size) { n -> progress("Verified ${mb(n)} of ${mb(size)}") } }
        if (r.sha256 != prefs.getString("sha", null)) throw IOException("HASH MISMATCH: ${r.sha256}")
        return "MATCH, ${rate(r.bytes, System.nanoTime() - start)}. Only meaningful if you ejected and replugged."
    }

    private fun mb(bytes: Long) = "%.1f MB".format(bytes / 1e6)
    private fun rate(bytes: Long, ns: Long) = "%.1f MB/s".format(bytes / 1e6 / (maxOf(ns, 1) / 1e9))

    companion object {
        private const val PICK = 2
    }
}
