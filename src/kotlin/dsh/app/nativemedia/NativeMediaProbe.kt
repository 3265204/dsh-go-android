package dsh.app.nativemedia

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.util.Log
import dsh.app.BuildConfig

/**
 * Debug-only activity gate simulator. Broadcast [ACTION] with cmd=speech and edge=start or end;
 * cmd=state logs the current gate state without changing it.
 */
internal object NativeMediaProbe {
    const val ACTION = "${BuildConfig.APPLICATION_ID}.MEDIA_PROBE"

    fun register(context: Context, onEdge: (SpeechGate.Edge) -> Unit, state: () -> String): BroadcastReceiver {
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(c: Context, intent: Intent) {
                if (intent.getStringExtra("cmd") == "speech") {
                    onEdge(if (intent.getStringExtra("edge") == "end") SpeechGate.Edge.END else SpeechGate.Edge.START)
                }
                Log.i("DshMedia", "probe ${state()}")
            }
        }
        val filter = IntentFilter(ACTION)
        // Exported so adb's shell can reach it; debuggable builds only.
        if (Build.VERSION.SDK_INT >= 33) context.registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED) else context.registerReceiver(receiver, filter)
        return receiver
    }
}
