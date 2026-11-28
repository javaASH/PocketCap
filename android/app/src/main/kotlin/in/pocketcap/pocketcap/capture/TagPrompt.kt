package `in`.pocketcap.pocketcap.capture

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import `in`.pocketcap.pocketcap.MainActivity
import `in`.pocketcap.pocketcap.R

/** Entry point for every captured payment: save it, then ask "What was it?". */
object Capture {
    private const val LOG_TAG = "PocketCapCapture"

    fun handle(context: Context, payment: Payment?, atMs: Long) {
        // Diagnostics only: whether a message was a payment. Never logs the message text.
        Log.i(LOG_TAG, if (payment == null) "message ignored (not a recognised payment)"
            else "${payment.source} ${if (payment.isDebit) "debit" else "credit"} of ${payment.amountPaise} paise to ${payment.merchant}")
        // Money coming in (salary, refunds, friends paying back) is milestone 4.
        if (payment == null || !payment.isDebit) return
        val queue = CaptureQueue(context)
        val id = queue.add(payment, atMs) ?: return Unit.also { Log.i(LOG_TAG, "not saved (duplicate or app not set up)") }
        TagPrompt.show(context, id, payment, CaptureLogic.promptCategories(queue.rememberedCategory(payment.merchant), queue.dailyCategories()))
        CaptureEvents.onChanged?.invoke() // an open app shows it in To-tag right away
    }
}

/** The "₹180 to Third Wave Coffee — What was it?" notification with one-tap category buttons. */
object TagPrompt {
    private const val CHANNEL = "capture"
    const val ACTION_TAG = "in.pocketcap.pocketcap.TAG_PAYMENT"
    const val EXTRA_ID = "id"
    const val EXTRA_CATEGORY = "category"
    private const val NOTIFICATION_BASE = 1000 // ids 1 and 2 are the day-end notifications

    fun notificationId(captureId: Long) = NOTIFICATION_BASE + captureId.toInt()

    fun show(context: Context, id: Long, p: Payment, categories: List<String>) {
        val nm = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Payment prompts", NotificationManager.IMPORTANCE_HIGH)
                    .apply { description = "Asks what each payment was, right after you pay" })
        }
        val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        val openApp = PendingIntent.getActivity(
            context, notificationId(id), Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), flags)

        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
        builder.setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("${CaptureLogic.formatInr(p.amountPaise)} to ${p.merchant ?: "someone"}")
            .setContentText("What was it? Tap a category, or open PocketCap.")
            .setContentIntent(openApp)
            .setAutoCancel(true)
        categories.forEachIndexed { i, category ->
            val tag = PendingIntent.getBroadcast(
                context, notificationId(id) * 10 + i,
                Intent(context, TagActionReceiver::class.java).setAction(ACTION_TAG)
                    .putExtra(EXTRA_ID, id).putExtra(EXTRA_CATEGORY, category),
                flags)
            builder.addAction(Notification.Action.Builder(null, CaptureLogic.label(category), tag).build())
        }
        builder.addAction(Notification.Action.Builder(null, "More…", openApp).build())
        nm.notify(notificationId(id), builder.build())
    }
}

/** A category button on the prompt was tapped: record it and clear the notification. */
class TagActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != TagPrompt.ACTION_TAG) return
        val id = intent.getLongExtra(TagPrompt.EXTRA_ID, -1)
        val category = intent.getStringExtra(TagPrompt.EXTRA_CATEGORY) ?: return
        if (id < 0) return
        val pending = goAsync()
        CaptureEvents.executor.execute {
            try {
                CaptureQueue(context).tag(id, category)
                context.getSystemService(NotificationManager::class.java).cancel(TagPrompt.notificationId(id))
                CaptureEvents.onChanged?.invoke() // an open app imports it as a spend right away
            } finally {
                pending.finish()
            }
        }
    }
}
