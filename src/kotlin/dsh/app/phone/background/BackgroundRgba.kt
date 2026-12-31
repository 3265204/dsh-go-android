package dsh.app.phone.background

import java.nio.ByteBuffer

/** Valid only while the source image is open. A retained preview always owns its packed array. */
internal object BackgroundRgba {
    fun pack(plane: ByteBuffer, width: Int, height: Int, pixelStride: Int, rowStride: Int,
             retain: Boolean = false): ByteBuffer? {
        if (width <= 0 || height <= 0 || pixelStride != 4 || width * 4L > rowStride) return null
        val rowBytes = width * 4
        // ImageReader need not supply padding after the last row. Never widen the original limit.
        if ((height - 1L) * rowStride + rowBytes > plane.remaining()) return null
        val source = plane.slice()
        val size = rowBytes * height
        if (rowStride == rowBytes) {
            source.limit(size)
            if (!retain) return source
        }
        val packed = ByteArray(size)
        if (rowStride == rowBytes) {
            source.get(packed)
        } else {
            for (row in 0 until height) {
                source.position(row * rowStride)
                source.get(packed, row * rowBytes, rowBytes)
            }
        }
        return ByteBuffer.wrap(packed)
    }
}
