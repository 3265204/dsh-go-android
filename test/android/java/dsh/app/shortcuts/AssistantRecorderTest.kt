package dsh.app.shortcuts

import dsh.app.nativemedia.TurnPause
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class AssistantRecorderTest {
    @Test fun reportsNormalizedLevelsEveryFiftyMillisecondsWithoutChangingAudio() {
        val audio = ShortArray(4800)
        audio.fill(1024, 1600, 3200)
        audio.fill(Short.MAX_VALUE, 3200)
        val levels = mutableListOf<Float>()
        val pcm = record(audio, chunk = 97) { levels.add(it) }
        assertArrayEquals(checkNotNull(record(audio)), pcm)
        assertArrayEquals(floatArrayOf(0f, 0f, 0.5f, 0.5f, 1f, 1f), levels.toFloatArray(), 0.01f)
    }

    @Test fun manualStopPreservesSignedLittleEndianSamplesAcrossPartialReads() {
        val audio = ShortArray(4001) { if (it % 2 == 0) 0x1234 else -2 }
        val pcm = checkNotNull(record(audio, chunk = 97))
        assertEquals(8002, pcm.size)
        assertArrayEquals(byteArrayOf(0x34, 0x12, -2, -1), pcm.copyOf(4))
        assertArrayEquals(byteArrayOf(0x34, 0x12), pcm.copyOfRange(8000, 8002))
    }

    @Test fun silenceBriefNoiseAndVeryShortTakesDoNotReachRecognition() {
        assertNull(record(ShortArray(32_000)))
        assertNull(record(ShortArray(16_000) { if (it < 640) 8000 else 0 }))
        assertNull(record(ShortArray(2400) { 8000 }))
    }

    @Test fun endsAtSustainedPauseAfterSpeech() {
        val audio = ShortArray(64_000) { if (it in 8000 until 16_000) 8000 else 0 }
        val pcm = checkNotNull(record(audio))
        assertEquals((16_000 + TurnPause.NORMAL.hangoverMs * 16) * 2, pcm.size)
    }

    @Test fun continuousAudioIsCappedAtThirtySeconds() {
        val pcm = checkNotNull(record(ShortArray(31 * 16_000) { 8000 }))
        assertEquals(30 * 16_000 * 2, pcm.size)
    }

    @Test fun captureErrorAfterSpeechDiscardsTheEntireClip() {
        var reads = 0
        val pcm = AssistantRecorder.readPcm({ false }) { frame, _, count ->
            frame.fill(8000)
            if (reads++ < 20) count else -1
        }
        assertNull(pcm)
    }

    private fun record(audio: ShortArray, chunk: Int = 320, onLevel: (Float) -> Unit = {}): ByteArray? {
        var pos = 0
        return AssistantRecorder.readPcm({ pos == audio.size }, onLevel) { frame, offset, count ->
            val n = minOf(count, chunk, audio.size - pos)
            audio.copyInto(frame, offset, pos, pos + n)
            pos += n
            n
        }
    }
}
