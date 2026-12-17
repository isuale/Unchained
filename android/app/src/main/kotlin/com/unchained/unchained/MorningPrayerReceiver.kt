package com.unchained.unchained

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * The daily morning re-lock of the prayer app-locker.
 *
 * Every day at [AppLockState.nextReset] (07:00 Portugal / 08:00 Spain) an alarm
 * fires here. If the locker is on and the apps aren't still inside an unlock
 * window, we bring the prayer gate to the front on our own, without waiting for
 * the user to open an app, so the first thing they see after waking up is the
 * lock. Launched while the screen is off, the gate sits behind the keyguard
 * and is the first thing shown after unlocking.
 *
 * Starting an activity from the background is normally refused, but it is
 * allowed while the system has our accessibility service bound, which is the
 * case whenever the app-lock can work at all. A notification goes up too, as a
 * second way in if the OS refuses the launch anyway.
 *
 * Nothing here makes a sound: no ringing, no vibration, no screen turning on.
 * The alarm only wakes the CPU for a moment; the gate is simply waiting for
 * the user whenever they wake up on their own.
 *
 * Like [BreakAlarmReceiver], this runs with the app closed: no Flutter, no DB,
 * only [AppLockState]'s SharedPreferences.
 */
class MorningPrayerReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "UnchainedMorning"
        private const val ACTION_FIRE = "com.unchained.unchained.MORNING_PRAYER"
        private const val REQUEST_CODE = 7700
        // Silent by design: the reset must never wake the user up, only be
        // waiting when they pick the phone up. (A new id, because a channel's
        // importance can't be lowered once Android has created it.)
        private const val CHANNEL_ID = "morning_prayer_silent"
        private const val NOTIF_ID = 7701

        /** Clears the "apps locked" notification once the user has prayed. */
        fun dismissNotification(ctx: Context) {
            ctx.getSystemService(NotificationManager::class.java)?.cancel(NOTIF_ID)
        }

        /** (Re)arms the alarm for the next daily reset. Safe to call often. */
        fun schedule(ctx: Context) {
            val am = ctx.getSystemService(AlarmManager::class.java) ?: return
            val at = AppLockState.nextReset(System.currentTimeMillis())
            val pi = PendingIntent.getBroadcast(
                ctx,
                REQUEST_CODE,
                Intent(ctx, MorningPrayerReceiver::class.java).setAction(ACTION_FIRE),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            try {
                val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                    am.canScheduleExactAlarms()
                if (exact) {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                } else {
                    // Inexact still pierces Doze; it just lands a few minutes late.
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                }
                Log.i(TAG, "morning prayer alarm set for $at (exact=$exact)")
            } catch (e: SecurityException) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
                Log.w(TAG, "morning prayer alarm fell back to inexact", e)
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != ACTION_FIRE) return
        // Always arm tomorrow's alarm first, whatever happens below.
        schedule(context)

        if (!AppLockState.isActive(context)) return
        // Someone who prayed early (within the grace before the reset) is still
        // unlocked; their apps re-lock tomorrow morning instead.
        if (AppLockState.isUnlocked(context)) return

        Log.i(TAG, "morning reset: raising prayer gate")
        try {
            context.startActivity(
                Intent(context, MainActivity::class.java).apply {
                    addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP
                    )
                    putExtra(MainActivity.EXTRA_SHOW_PRAYER, true)
                    // Dart only raises the enforced gate for a non-null trigger
                    // package; our own name marks "the morning reset raised this".
                    putExtra(MainActivity.EXTRA_PRAYER_PACKAGE, context.packageName)
                }
            )
        } catch (e: Exception) {
            Log.w(TAG, "could not launch prayer gate from background", e)
        }
        showNotification(context)
    }

    private fun showNotification(context: Context) {
        val nm = context.getSystemService(NotificationManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(
                    CHANNEL_ID,
                    "Morning prayer",
                    NotificationManager.IMPORTANCE_LOW,
                ).apply {
                    description = "Silently shows that your apps locked again for the morning prayer."
                    setSound(null, null)
                    enableVibration(false)
                    enableLights(false)
                }
            )
        }
        val open = PendingIntent.getActivity(
            context,
            REQUEST_CODE,
            Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                putExtra(MainActivity.EXTRA_SHOW_PRAYER, true)
                putExtra(MainActivity.EXTRA_PRAYER_PACKAGE, context.packageName)
            },
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val notif = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notif_break_shield)
            .setContentTitle("Good morning 🙏")
            .setContentText("Your apps are locked. Pray to unlock them for the day.")
            .setContentIntent(open)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setSilent(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .build()
        try {
            nm.notify(NOTIF_ID, notif)
        } catch (e: SecurityException) {
            // POST_NOTIFICATIONS denied: the activity launch above still stands.
            Log.w(TAG, "notification not allowed", e)
        }
    }
}
