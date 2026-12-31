package dsh.app.phone.a11y

/** Pixel readiness only. Secure-window checks and permission to publish remain independent. */
internal object ScreenFrameContent {
    fun isBlank(width: Int, height: Int, background: Boolean, readRow: (Int, IntArray) -> Unit): Boolean {
        if (width <= 0 || height <= 0) return true
        val row = IntArray(width)
        val dx = (width / 24).coerceAtLeast(1)
        val dy = (height / 48).coerceAtLeast(1)
        val columns = if (background) (width - 1) / dx + 1 else 32
        val rows = if (background) (height - 1) / dy + 1 else 32
        val total = rows * columns
        val limit = if (background) total * 2 / 100 else total - total * 97 / 100
        var visible = 0
        for (iy in 0 until rows) {
            readRow(if (background) iy * dy else (height - 1) * iy / 31, row)
            for (ix in 0 until columns) {
                val pixel = row[if (background) ix * dx else (width - 1) * ix / 31]
                val r = pixel ushr 16 and 255
                val g = pixel ushr 8 and 255
                val b = pixel and 255
                val level = if (background) (r * 30 + g * 59 + b * 11) / 100 else maxOf(r, g, b)
                if (level >= 12 && ++visible > limit) return false
            }
        }
        // A short label on an OLED-black page can miss every point of the coarse grid.
        // Probe only the interior, so a status bar or navigation pill is not enough.
        val inset = height / 10
        val end = height - inset - 2
        val step = ((end - inset + 179) / 180).coerceAtLeast(1)
        for (y in inset until end step step) {
            readRow(y, row)
            if (!hasStrokes(row)) continue
            readRow(y + 2, row)
            if (hasStrokes(row)) return false
        }
        return true
    }

    private fun hasStrokes(row: IntArray): Boolean {
        var count = 0
        var length = 0
        for (pixel in row) {
            val peak = maxOf(pixel ushr 16 and 255, pixel ushr 8 and 255, pixel and 255)
            if (peak >= 64) {
                length++
            } else {
                if (length in 2..row.size / 12 && ++count >= 4) return true
                length = 0
            }
        }
        return false
    }
}
