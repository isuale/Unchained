package com.unchained.unchained

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/// Brings the DNS-blocking tunnel back up after the device restarts.
///
/// Without this, rebooting the phone was a free escape: the VPN service dies with
/// the OS, nothing restarts it, and protection stays off until the user opens the
/// app and toggles it back on by hand. The Drift `protectionEnabled` flag still
/// said "on", but nothing acted on it.
///
/// We can't read the Drift DB from here (it's Dart-side, and no Flutter engine is
/// running this early), so we read the native mirror written by
/// [BlockingService.setDesiredEnabled] on every explicit start/stop.
class BootReceiver : BroadcastReceiver() {

    companion object {
        // NOT "BootReceiver": the Android framework has its own
        // com.android.server.BootReceiver logging under that exact tag, so
        // filtering logcat on it returns the system's lines mixed with ours.
        const val TAG = "UnchainedBoot"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        Log.d(TAG, "onReceive action=$action")

        when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            "android.intent.action.QUICKBOOT_POWERON",
            Intent.ACTION_MY_PACKAGE_REPLACED -> restoreProtection(context)
            // Set before the "Alarms & reminders" permission was granted, the 7am
            // prayer re-lock alarm is inexact (Android may fire it up to an hour
            // late). Re-arm it now that it can be exact.
            "android.app.action.SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED" ->
                MorningPrayerReceiver.schedule(context)
            else -> return
        }
    }

    private fun restoreProtection(context: Context) {
        BlockingService.restoreIfDesired(context, "boot")
        // A restart wipes every pending AlarmManager alarm, so the "your break
        // just unlocked" wake-up would silently never arrive. Put them back from
        // the schedule BreakNotifier mirrors into SharedPreferences.
        BreakNotifier.rescheduleAfterReboot(context)
        // Same for the daily 07:00 (Portugal) prayer re-lock.
        MorningPrayerReceiver.schedule(context)
    }
}
