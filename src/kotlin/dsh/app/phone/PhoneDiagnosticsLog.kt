package dsh.app.phone

import android.util.Log
import java.io.File

/** Persistent local record for phone-control routing and background-screen failures.
 * Never uploads anything; keeps the newest records in bounded rotating files. */
object PhoneDiagnosticsLog {
    private const val TAG = "DshPhoneEvent"
    private const val MAX_BYTES = 2L * 1024 * 1024
    private const val BACKUPS = 2
    @Volatile private var file: File? = null
    private val lock = Any()

    fun init(directory: File) = synchronized(lock) {
        file = File(directory, "phone-control-events.jsonl")
    }

    fun event(event: String, fields: Map<String, Any?> = emptyMap()) {
        val record = linkedMapOf<String, Any?>("time" to System.currentTimeMillis(), "event" to event)
        record.putAll(fields)
        val line = try { Json.write(record) } catch (_: Exception) { return }
        Log.i(TAG, line)
        synchronized(lock) {
            val current = file ?: return
            try {
                current.parentFile?.mkdirs()
                if (current.length() >= MAX_BYTES) rotate(current)
                current.appendText(line + "\n")
            } catch (_: Exception) {
                // Diagnostics must never change phone-control behavior.
            }
        }
    }

    private fun rotate(current: File) {
        for (index in BACKUPS downTo 1) {
            val source = if (index == 1) current else File(current.parentFile, "${current.name}.${index - 1}")
            if (!source.exists()) continue
            val target = File(current.parentFile, "${current.name}.$index")
            if (target.exists()) target.delete()
            source.renameTo(target)
        }
    }

    fun tail(limit: Int = 500, maxChars: Int = 200_000): String = synchronized(lock) {
        val current = file ?: return ""
        val lines = buildList {
            for (index in BACKUPS downTo 1) {
                val old = File(current.parentFile, "${current.name}.$index")
                if (old.exists()) addAll(runCatching { old.readLines() }.getOrDefault(emptyList()))
            }
            if (current.exists()) addAll(runCatching { current.readLines() }.getOrDefault(emptyList()))
        }
        lines.takeLast(limit.coerceIn(1, 5000)).joinToString("\n").takeLast(maxChars.coerceIn(1, 2_000_000))
    }
}
