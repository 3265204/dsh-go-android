package dsh.app.theme

import android.content.Context
import android.content.res.Configuration
import kotlin.math.pow

/** Native dialogs can outlive Flutter. Never let a theme pack hide text or a consent button. */
internal data class NativePopupPalette(val surface: Int, val ink: Int, val accent: Int, val onAccent: Int) {
    companion object {
        fun read(context: Context): NativePopupPalette {
            val saved = runCatching {
                context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    .getString("flutter.appearance.phone_prompt_palette", null)
            }.getOrNull()
            val night = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
            return resolve(saved, night == Configuration.UI_MODE_NIGHT_YES)
        }

        /** Four opaque ARGB words from publishPromptPalette, in the app's chosen brightness. */
        fun resolve(saved: String?, night: Boolean): NativePopupPalette {
            val fallback = if (night) DARK else LIGHT
            if (saved == null || saved.length != 32) return fallback
            val (surface, ink, primary, onPrimary) = saved.chunked(8).map {
                it.toUIntOrNull(16)?.toInt()?.takeIf { color -> color ushr 24 == 255 } ?: return fallback
            }
            val text = readable(ink, surface)
            val accent = if (contrast(primary, surface) >= 3) primary else text
            return NativePopupPalette(surface, text, accent, readable(onPrimary, accent))
        }

        private val DARK = NativePopupPalette(0xFF262A34.toInt(), 0xFFE6E9F0.toInt(), 0xFF97B1F0.toInt(), 0xFF121C34.toInt())
        private val LIGHT = NativePopupPalette(0xFFF5F7FC.toInt(), 0xFF1E232E.toInt(), 0xFF4B67B4.toInt(), 0xFFFFFFFF.toInt())

        private fun readable(fg: Int, bg: Int): Int = when {
            contrast(fg, bg) >= 4.5 -> fg
            contrast(0xFF000000.toInt(), bg) >= 4.5 -> 0xFF000000.toInt()
            else -> 0xFFFFFFFF.toInt()
        }

        private fun contrast(a: Int, b: Int): Double {
            fun luminance(color: Int): Double {
                fun linear(shift: Int): Double {
                    val c = ((color ushr shift) and 255) / 255.0
                    return if (c <= 0.04045) c / 12.92 else ((c + 0.055) / 1.055).pow(2.4)
                }
                return 0.2126 * linear(16) + 0.7152 * linear(8) + 0.0722 * linear(0)
            }
            val x = luminance(a)
            val y = luminance(b)
            return (maxOf(x, y) + 0.05) / (minOf(x, y) + 0.05)
        }
    }
}
