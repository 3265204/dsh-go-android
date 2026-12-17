package dsh.app.phone.background

import android.app.AlarmManager
import android.app.PendingIntent
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import dsh.app.phone.PhoneControl
import dsh.app.phone.a11y.A11yKeeper

/**
 * One boot opportunity, not a periodic service or an authorization bypass: it only asks the
 * keeper to restore what the person chose to keep. A stopped job's late [jobFinished] is ignored.
 */
class PrivilegedKeepJob : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        Thread({
            try {
                if (wanted(applicationContext) != "off") {
                    A11yKeeper.check(applicationContext)
                    BackgroundControl.get(applicationContext).restoreKeptChannel()?.get()
                }
            } catch (_: Exception) {
                // The keeper reports the observed failure in status, never raw process output.
            } finally {
                jobFinished(params, false)
            }
        }, "dsh-privileged-boot").apply { isDaemon = true }.start()
        return true
    }

    // No retry: the next foreground, task or channel event restores again.
    override fun onStopJob(params: JobParameters): Boolean = false

    class Receiver : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            val app = context.applicationContext
            when (intent.action) {
                ACTION_KEEP_TICK -> enqueue(app)
                Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED,
                Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED -> schedule(app)
            }
        }
    }

    companion object {
        private const val JOB_ID = 0x44534850
        private const val ALARM_REQUEST = 0x44534851
        private const val TICK_MS = 15 * 60 * 1000L
        const val ACTION_KEEP_TICK = "dsh.action.PRIVILEGED_KEEP_TICK"

        private fun wanted(context: Context): String {
            if (Build.VERSION.SDK_INT < BackgroundPolicy.MIN_SDK || !PhoneControl.switchedOn(context)) return "off"
            return context.getSharedPreferences("phone-privileged-keep", Context.MODE_PRIVATE)
                .getString("keptMode", "off")?.takeIf { it in PrivilegedKeepState.MODES } ?: "off"
        }

        private fun pendingIntent(context: Context): PendingIntent =
            PendingIntent.getBroadcast(
                context, ALARM_REQUEST,
                Intent(context, Receiver::class.java).setAction(ACTION_KEEP_TICK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

        /**
         * Inexact wakeups are enough for a recovery check: exact alarms are for user-visible timing,
         * and Android 12+ would require a separate permission for them.
         */
        fun arm(context: Context) {
            if (wanted(context) == "off") return
            val alarm = context.getSystemService(AlarmManager::class.java)
            runCatching {
                alarm.setInexactRepeating(
                    AlarmManager.RTC_WAKEUP,
                    System.currentTimeMillis() + TICK_MS,
                    TICK_MS,
                    pendingIntent(context),
                )
            }
        }

        private fun enqueue(context: Context) {
            val mode = wanted(context)
            if (mode == "off") return
            val job = JobInfo.Builder(JOB_ID, ComponentName(context, PrivilegedKeepJob::class.java))
            if (mode == "adb") job.setRequiredNetwork(NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_WIFI).build())
            runCatching { context.getSystemService(JobScheduler::class.java).schedule(job.build()) }
        }

        fun schedule(context: Context) {
            if (wanted(context) == "off") { cancel(context); return }
            arm(context)
            enqueue(context)
        }

        fun cancel(context: Context) {
            context.getSystemService(AlarmManager::class.java).cancel(pendingIntent(context))
            runCatching { context.getSystemService(JobScheduler::class.java).cancel(JOB_ID) }
        }
    }
}
