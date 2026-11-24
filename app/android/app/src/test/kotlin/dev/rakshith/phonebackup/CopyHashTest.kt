package dev.rakshith.phonebackup

import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.io.OutputStream
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class CopyHashTest {
    @Test fun knownHash() {
        val r = CopyHash.run(ByteArrayInputStream("abc".toByteArray()), null, 3)
        assertEquals("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", r.sha256)
    }

    @Test fun emptyFile() {
        val r = CopyHash.run(ByteArrayInputStream(ByteArray(0)), null, 0)
        assertEquals("e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", r.sha256)
    }

    @Test fun copiesAcrossBuffersWithShortReads() {
        val data = ByteArray(3_000_001) { (it * 31).toByte() }
        val short = object : InputStream() {
            val inner = ByteArrayInputStream(data)
            override fun read() = inner.read()
            override fun read(b: ByteArray, off: Int, len: Int) =
                inner.read(b, off, minOf(len, 7777))
        }
        val out = ByteArrayOutputStream()
        val r = CopyHash.run(short, out, data.size.toLong())
        assertArrayEquals(data, out.toByteArray())
        assertEquals(CopyHash.run(ByteArrayInputStream(data), null, data.size.toLong()).sha256, r.sha256)
    }

    @Test fun truncatedOrGrownSourceFails() {
        for (expected in listOf(2L, 4L)) {
            assertThrows(IOException::class.java) {
                CopyHash.run(ByteArrayInputStream("abc".toByteArray()), null, expected)
            }
        }
    }

    @Test fun writeErrorPropagates() {
        val full = object : OutputStream() {
            override fun write(b: Int) = throw IOException("disk full")
            override fun write(b: ByteArray, off: Int, len: Int) = throw IOException("disk full")
        }
        assertThrows(IOException::class.java) {
            CopyHash.run(ByteArrayInputStream("abc".toByteArray()), full, 3)
        }
    }
}
