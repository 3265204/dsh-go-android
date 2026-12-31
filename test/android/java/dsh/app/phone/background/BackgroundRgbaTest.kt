package dsh.app.phone.background

import java.nio.ByteBuffer
import org.junit.Assert.*
import org.junit.Test

class BackgroundRgbaTest {
    @Test fun tightCaptureBorrowsOnlyTheVisibleSliceUntilImageClose() {
        val source = ByteBuffer.allocateDirect(24)
        for (i in 0 until 24) source.put(i, i.toByte())
        source.position(4)
        val pixels = checkNotNull(BackgroundRgba.pack(source, 2, 2, 4, 8))
        assertTrue(pixels.isDirect)
        assertEquals(16, pixels.remaining())
        assertEquals(4, pixels.get(0).toInt())
        assertEquals(19, pixels.get(15).toInt())
        assertEquals(4, source.position())
        assertEquals(24, source.limit())
    }

    @Test fun retainedPreviewOutlivesTheBufferAndDoesNotIncludePadding() {
        for (stride in listOf(8, 12)) {
            // ImageReader may omit padding after the last row.
            val source = ByteBuffer.allocateDirect(stride + 8)
            for (i in 0 until 8) {
                source.put(i, i.toByte())
                source.put(i + stride, (i + 8).toByte())
            }
            val pixels = checkNotNull(BackgroundRgba.pack(source, 2, 2, 4, stride, retain = true))
            source.put(0, 99)
            assertArrayEquals(ByteArray(16) { it.toByte() }, pixels.array())
        }
    }

    @Test fun shortLimitNeverWidensIntoTheUnpublishedTailOfABuffer() {
        val source = ByteBuffer.allocate(64)
        source.limit(15)
        assertNull(BackgroundRgba.pack(source, 2, 2, 4, 8))
        assertNull(BackgroundRgba.pack(source, 2, 2, 4, 12))
        assertNull(BackgroundRgba.pack(source, 2, 2, 4, 7))
        assertNull(BackgroundRgba.pack(source, 2, 2, 3, 8))
        assertNull(BackgroundRgba.pack(source, 0, 2, 4, 8))
        assertNull(BackgroundRgba.pack(source, Int.MAX_VALUE, 2, 4, Int.MAX_VALUE))
        assertEquals(15, source.limit())
    }
}
