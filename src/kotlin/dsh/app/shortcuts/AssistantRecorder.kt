package dsh.app.shortcuts

import android.annotation.SuppressLint
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import dsh.app.nativemedia.SpeechGate
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.concurrent.thread

/** One foreground utterance. Control calls, normalized levels and the result run on the main thread. */
internal class AssistantRecorder(
    private val onLevel: (Float) -> Unit = {},
    private val onResult: (ByteArray?) -> Unit,
) {
    private val main = Handler(Looper.getMainLooper())
    private val timeout = Runnable { stop() }
    private var current: Take? = null

    /** A failed start returns false without scheduling a callback. */
    @SuppressLint("MissingPermission") // AssistantActivity checks RECORD_AUDIO before an explicit recording.
    fun start(): Boolean {
        if (current != null) return false
        val channel = AudioFormat.CHANNEL_IN_MONO
        val format = AudioFormat.ENCODING_PCM_16BIT
        val input = runCatching {
            val min = AudioRecord.getMinBufferSize(RATE, channel, format)
            if (min <= 0) return false
            AudioRecord(MediaRecorder.AudioSource.VOICE_RECOGNITION, RATE, channel, format, maxOf(min, RATE / 5 * 2))
        }.getOrNull() ?: return false
        val take = Take(input)
        try {
            check(input.state == AudioRecord.STATE_INITIALIZED)
            input.startRecording()
            check(input.recordingState == AudioRecord.RECORDSTATE_RECORDING)
            current = take
            main.postDelayed(timeout, LIMIT_MS)
            thread(name = "dsh-assistant-recorder") {
                val pcm = try {
                    readPcm(
                        stopped = { take.stopped },
                        onLevel = { level ->
                            main.post {
                                if (current === take && !take.stopped) onLevel(level)
                            }
                        },
                        read = input::read,
                    )
                } catch (_: RuntimeException) {
                    null
                } finally {
                    take.release()
                }
                main.post {
                    if (current === take) {
                        current = null
                        main.removeCallbacks(timeout)
                        onResult(pcm)
                    } else {
                        pcm?.fill(0)
                    }
                }
            }
        } catch (_: RuntimeException) {
            current = null
            main.removeCallbacks(timeout)
            take.release()
            return false
        }
        return true
    }

    /** Finish the current recording, returning null for silence, very short clips or capture errors. */
    fun stop() {
        current?.stop()
    }

    /** Discard this take even if its result is already queued for delivery. */
    fun cancel() {
        val take = current ?: return
        current = null
        main.removeCallbacks(timeout)
        take.stop()
    }

    private class Take(private val input: AudioRecord) {
        @Volatile var stopped = false
            private set

        // The main thread can interrupt a blocking read. Only the reader releases the device.
        @Synchronized fun stop() {
            if (stopped) return
            stopped = true
            runCatching { input.stop() }
        }

        fun release() {
            stop()
            runCatching { input.release() }
        }
    }

    companion object {
        private const val RATE = 16_000
        private const val LIMIT_MS = 30_000L
        private const val LEVEL_MS = 50L

        /** Collect mono signed 16-bit samples in little-endian order, including any partial last frame. */
        internal fun readPcm(
            stopped: () -> Boolean,
            onLevel: (Float) -> Unit = {},
            read: (ShortArray, Int, Int) -> Int,
        ): ByteArray? {
            val gate = SpeechGate()
            val frame = ShortArray((RATE * SpeechGate.FRAME_MS / 1000).toInt())
            val bytes = ByteBuffer.allocate((RATE * LIMIT_MS / 1000 * 2).toInt()).order(ByteOrder.LITTLE_ENDIAN)
            val samples = bytes.asShortBuffer()
            var filled = 0
            var heardSpeech = false
            var nextLevelMs = LEVEL_MS
            var peak = 0f
            try {
                while (samples.hasRemaining() && !stopped()) {
                    val n = read(frame, filled, frame.size - filled)
                    if (n <= 0) {
                        if (!stopped()) return null
                        break
                    }
                    samples.put(frame, filled, n)
                    filled += n
                    if (filled < frame.size) continue
                    filled = 0
                    val level = SpeechGate.levelOf(frame, frame.size)
                    val elapsedMs = samples.position() * 1000L / RATE
                    // Show peaks from quiet speech to loud speech (-50 to -10 dBFS).
                    peak = maxOf(peak, ((level + 50.0) / 40.0).toFloat().coerceIn(0f, 1f))
                    if (elapsedMs >= nextLevelMs) {
                        onLevel(peak)
                        nextLevelMs += LEVEL_MS
                        peak = 0f
                    }
                    when (gate.consume(level, elapsedMs)) {
                        SpeechGate.Edge.START -> heardSpeech = true
                        SpeechGate.Edge.END -> break
                        SpeechGate.Edge.NONE -> Unit
                    }
                }
                if (!heardSpeech || samples.position() < RATE / 5) return null
                return bytes.array().copyOf(samples.position() * 2)
            } finally {
                frame.fill(0)
                bytes.array().fill(0)
            }
        }
    }
}
