package dev.local.reflection_app

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import org.json.JSONObject
import java.util.Calendar
import java.util.GregorianCalendar
import java.util.concurrent.Executors

internal object PracticeReminder {
    private const val alarm = "dev.local.reflection_app.PRACTICE_REMINDER"
    private const val channel = "practice_reminders"
    private const val id = 21

    fun allowed(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) return false
        val notifications = context.getSystemService(NotificationManager::class.java)
        return (Build.VERSION.SDK_INT < 24 || notifications.areNotificationsEnabled()) &&
            (Build.VERSION.SDK_INT < 26 ||
                notifications.getNotificationChannel(channel)?.importance != NotificationManager.IMPORTANCE_NONE)
    }

    private fun pending(context: Context) = PendingIntent.getBroadcast(
        context, id,
        Intent(context, PracticeReminderReceiver::class.java).setAction(alarm),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    )

    fun sync(context: Context, date: String?, minutes: Int?) {
        val manager = context.getSystemService(AlarmManager::class.java)
        val pending = pending(context)
        manager.cancel(pending)
        if (date == null || minutes == null) {
            context.getSystemService(NotificationManager::class.java).cancel(id)
            return
        }
        if (!allowed(context)) return
        val time = time(date, minutes)
        if (time.timeInMillis > System.currentTimeMillis()) {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time.timeInMillis, pending)
        }
    }

    fun restoreOrDeliver(context: Context, action: String?) {
        val encoded = DraftFile(context.noBackupFilesDir, "program").read()
        val reminder = encoded?.let { JSONObject(it).optJSONObject("calendar") }
            ?.optJSONObject("reminder")
        val date = reminder?.getString("date")
        val minutes = reminder?.getInt("minutes")
        if (action != alarm) {
            sync(context, date, minutes)
            return
        }
        if (date == null || minutes == null || !allowed(context)) return
        val due = time(date, minutes)
        val now = GregorianCalendar()
        if (due.after(now)) {
            sync(context, date, minutes)
            return
        }
        if (due.get(Calendar.YEAR) != now.get(Calendar.YEAR) ||
            due.get(Calendar.DAY_OF_YEAR) != now.get(Calendar.DAY_OF_YEAR)
        ) return
        notify(context)
    }

    private fun time(date: String, minutes: Int): Calendar {
        val (year, month, day) = date.split('-').map(String::toInt)
        return GregorianCalendar().apply {
            clear()
            set(year, month - 1, day, minutes / 60, minutes % 60)
        }
    }

    private fun notify(context: Context) {
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel(channel, "Напоминания", NotificationManager.IMPORTANCE_DEFAULT)
            )
        }
        val open = PendingIntent.getActivity(
            context, id, Intent(context, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE
        )
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(context, channel)
        } else {
            Notification.Builder(context)
        }
        manager.notify(id, builder
            .setSmallIcon(android.R.drawable.ic_popup_reminder)
            .setContentTitle(context.applicationInfo.loadLabel(context.packageManager))
            .setContentText("У вас есть напоминание.")
            .setContentIntent(open)
            .setAutoCancel(true)
            .build())
    }
}

class PracticeReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val result = goAsync()
        val action = intent.action
        executor.execute {
            try {
                PracticeReminder.restoreOrDeliver(context, action)
            } catch (_: Exception) {
                // Deliver only when the protected snapshot confirms the reminder.
            } finally {
                result.finish()
            }
        }
    }

    private companion object {
        val executor = Executors.newSingleThreadExecutor()
    }
}
