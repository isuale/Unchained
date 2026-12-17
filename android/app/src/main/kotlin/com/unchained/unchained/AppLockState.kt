package com.unchained.unchained

import android.content.Context
import java.time.Instant
import java.time.LocalTime
import java.time.ZoneId
import java.time.ZonedDateTime

/**
 * SharedPreferences-backed state for the prayer app-locker, written from Dart
 * (via the `unchained/applock` channel) and read by [UninstallGuardService].
 *
 * - which apps are locked (a per-package set, or "lock everything")
 * - the unlock window: once a prayer is completed, all locked apps are usable
 *   until [KEY_UNLOCKED_UNTIL] (wall-clock millis), then they re-lock.
 *
 * The window no longer lasts "24 hours from whenever you prayed" (which drifted
 * to a different re-lock time every day). It always ends at the next daily
 * reset: 07:00 Portugal time, which is the same instant as 08:00 Spain time all
 * year round (both follow the EU summer-time switch, one hour apart). At that
 * moment [MorningPrayerReceiver] also pops the prayer gate up on its own, so the
 * user wakes to a locked phone whatever time they actually get up.
 */
object AppLockState {
    private const val PREFS = "applock_state"
    private const val KEY_ENABLED = "lock_enabled"
    private const val KEY_LOCK_ALL = "lock_all"
    private const val KEY_PKGS = "locked_pkgs"
    private const val KEY_UNLOCKED_UNTIL = "unlocked_until"

    private fun prefs(ctx: Context) =
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun setConfig(ctx: Context, enabled: Boolean, lockAll: Boolean, pkgs: Set<String>) {
        prefs(ctx).edit()
            .putBoolean(KEY_ENABLED, enabled)
            .putBoolean(KEY_LOCK_ALL, lockAll)
            // Copy into a fresh set — SharedPreferences must not be handed a set
            // it will keep a reference to.
            .putStringSet(KEY_PKGS, HashSet(pkgs))
            .apply()
    }

    /**
     * The master switch. The prayer content is Christian, so a user of another
     * faith can switch the whole locker off in Settings; when off we gate
     * nothing, whatever the lock mode and package set still say.
     *
     * Defaults to true so an install that has never synced from Dart keeps the
     * historical behaviour rather than silently unlocking every app.
     */
    fun isEnabled(ctx: Context): Boolean = prefs(ctx).getBoolean(KEY_ENABLED, true)

    fun isLockAll(ctx: Context): Boolean = prefs(ctx).getBoolean(KEY_LOCK_ALL, false)

    fun lockedPkgs(ctx: Context): Set<String> =
        prefs(ctx).getStringSet(KEY_PKGS, emptySet()) ?: emptySet()

    /** Whether the locker guards anything at all. */
    fun isActive(ctx: Context): Boolean =
        isEnabled(ctx) && (isLockAll(ctx) || lockedPkgs(ctx).isNotEmpty())

    /** The daily reset: 07:00 in Lisbon (= 08:00 in Madrid). */
    private val RESET_ZONE: ZoneId = ZoneId.of("Europe/Lisbon")
    private val RESET_TIME: LocalTime = LocalTime.of(7, 0)

    /**
     * A prayer finished this close before the reset counts as that morning's
     * prayer: someone who wakes at 6:30 and prays shouldn't be locked again at
     * 7:00, thirty minutes later. Their window runs to the *following* reset.
     */
    private const val EARLY_PRAYER_GRACE_MS = 3L * 3_600_000L

    /** The first daily reset strictly after [nowMs]. */
    fun nextReset(nowMs: Long): Long {
        val now = ZonedDateTime.ofInstant(Instant.ofEpochMilli(nowMs), RESET_ZONE)
        var reset = now.with(RESET_TIME)
        if (!reset.isAfter(now)) reset = reset.plusDays(1)
        return reset.toInstant().toEpochMilli()
    }

    /** When a prayer finished at [nowMs] should re-lock the apps. */
    fun unlockUntilFor(nowMs: Long): Long {
        val next = nextReset(nowMs)
        return if (next - nowMs < EARLY_PRAYER_GRACE_MS) nextReset(next) else next
    }

    /**
     * Open the "apps unlocked" window until the next daily reset (see
     * [unlockUntilFor]). The old fixed-hours window is gone, so there is no
     * duration to pass in any more.
     */
    fun openUnlockWindow(ctx: Context) {
        val until = unlockUntilFor(System.currentTimeMillis())
        prefs(ctx).edit().putLong(KEY_UNLOCKED_UNTIL, until).apply()
    }

    fun unlockedUntil(ctx: Context): Long = prefs(ctx).getLong(KEY_UNLOCKED_UNTIL, 0L)

    fun isUnlocked(ctx: Context): Boolean =
        System.currentTimeMillis() < prefs(ctx).getLong(KEY_UNLOCKED_UNTIL, 0L)

    /**
     * Whether opening [pkg] should raise the prayer gate right now: the locker
     * is guarding this app, we're outside the unlock window, and it isn't an
     * exempt (system / launcher / our own) package.
     */
    fun shouldLock(ctx: Context, pkg: String, exempt: Set<String>): Boolean {
        if (!isEnabled(ctx)) return false
        if (pkg in exempt) return false
        if (isUnlocked(ctx)) return false
        if (isLockAll(ctx)) return true
        return pkg in lockedPkgs(ctx)
    }
}
