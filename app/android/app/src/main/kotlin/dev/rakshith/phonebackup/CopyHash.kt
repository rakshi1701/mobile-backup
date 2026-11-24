package dev.rakshith.phonebackup

import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import java.security.MessageDigest

/** Copy and hash logic with no Android imports, so it runs in plain JVM tests. */
object CopyHash {
    private const val BUFFER = 1 shl 20

    class Result(
        val bytes: Long,
        val sha256: String,
        val readNs: Long,
        val hashNs: Long,
        val writeNs: Long,
    )

    /**
     * Reads [input] to the end, hashing it and writing to [output] if given.
     * Throws if the byte count differs from [expectedSize].
     */
    fun run(
        input: InputStream,
        output: OutputStream?,
        expectedSize: Long,
        onProgress: (Long) -> Unit = {},
    ): Result {
        val digest = MessageDigest.getInstance("SHA-256")
        val buffer = ByteArray(BUFFER)
        var total = 0L
        var readNs = 0L
        var hashNs = 0L
        var writeNs = 0L
        while (true) {
            val t0 = System.nanoTime()
            val n = input.read(buffer)
            val t1 = System.nanoTime()
            readNs += t1 - t0
            if (n < 0) break
            digest.update(buffer, 0, n)
            val t2 = System.nanoTime()
            hashNs += t2 - t1
            if (output != null) {
                output.write(buffer, 0, n)
                writeNs += System.nanoTime() - t2
            }
            total += n
            onProgress(total)
        }
        if (total != expectedSize) {
            throw IOException("Size mismatch: expected $expectedSize bytes, read $total")
        }
        val hex = digest.digest().joinToString("") { "%02x".format(it) }
        return Result(total, hex, readNs, hashNs, writeNs)
    }
}
