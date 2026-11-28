package `in`.pocketcap.pocketcap.capture

import android.app.Notification
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/** New SMS (RECEIVE_SMS only; the inbox is never read). The text is parsed and then dropped. */
class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val parts = Telephony.Sms.Intents.getMessagesFromIntent(intent) ?: return
        // Long SMS arrive in several parts from the same sender.
        val bodies = parts.groupBy { it.originatingAddress }.values.map { msgs -> msgs.joinToString("") { it.messageBody ?: "" } }
        val atMs = System.currentTimeMillis()
        // Off the main thread: the queue write may retry while the open app holds the database.
        // goAsync keeps the process alive until the write is done.
        val pending = goAsync()
        CaptureEvents.executor.execute {
            try {
                bodies.forEach { Capture.handle(context, PaymentParser.parseSms(it), atMs) }
            } finally {
                pending.finish()
            }
        }
    }
}

/** GPay / PhonePe / Paytm payment notifications (needs "Notification access" in Android settings). */
class PaymentNotificationListener : NotificationListenerService() {
    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (sbn.packageName == packageName) return // never react to our own prompts
        val extras = sbn.notification.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
        val text = (extras.getCharSequence(Notification.EXTRA_BIG_TEXT) ?: extras.getCharSequence(Notification.EXTRA_TEXT))?.toString()
        val from = sbn.packageName
        val atMs = System.currentTimeMillis()
        CaptureEvents.executor.execute { Capture.handle(this, PaymentParser.parseAppNotification(from, title, text), atMs) }
    }
}
