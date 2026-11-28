package `in`.pocketcap.pocketcap.capture

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Writes captured payments into the app's own SQLite file (the same one Dart opens).
 * Schema and time format must match lib/budget/budget_store.dart (`captured`, `merchant_category`, `kv`).
 */
class CaptureQueue(private val context: Context) {
    // Dart's DateTime.toIso8601String() for local times, so both sides read and sort the same strings.
    private fun iso(ms: Long) = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US).format(Date(ms))
    private fun parseIso(s: String) = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS", Locale.US).parse(s)?.time

    /** Null until the user has set up a plan (no database yet), or if the file can't be opened. */
    private fun <T> withDb(block: (SQLiteDatabase) -> T): T? {
        val file = context.getDatabasePath("pocketcap.db")
        if (!file.exists()) return null
        // The open app may hold the write lock for a moment; retrying beats losing the payment.
        // Runs on CaptureEvents.executor, never the main thread, so the sleeps cost nothing visible.
        repeat(ATTEMPTS) { attempt ->
            try {
                return SQLiteDatabase.openDatabase(file.path, null, SQLiteDatabase.OPEN_READWRITE).use(block)
            } catch (e: Exception) {
                if (attempt == ATTEMPTS - 1) {
                    Log.w(TAG, "capture database unavailable", e) // e.g. app not yet upgraded to v3; the payment can be added by hand
                } else {
                    Thread.sleep(RETRY_WAIT_MS)
                }
            }
        }
        return null
    }

    /** Saves a payment and returns its id, or null if it's a duplicate or there's nowhere to save it. */
    fun add(p: Payment, atMs: Long): Long? = withDb { db ->
        val recent = mutableListOf<Pair<Long, Long>>()
        db.rawQuery("SELECT amount_paise, captured_at FROM captured WHERE captured_at >= ?",
            arrayOf(iso(atMs - CaptureLogic.DUPLICATE_WINDOW_MS))).use { c ->
            while (c.moveToNext()) parseIso(c.getString(1))?.let { recent += c.getLong(0) to it }
        }
        if (CaptureLogic.isDuplicate(p.amountPaise, atMs, recent)) return@withDb null
        db.insert("captured", null, ContentValues().apply {
            put("captured_at", iso(atMs))
            put("amount_paise", p.amountPaise)
            put("merchant", p.merchant)
            put("source", p.source.name.lowercase())
            put("status", "new")
        }).takeIf { it != -1L }
    }

    /** Tag chosen from the notification. The app turns it into a spend next time it opens. */
    fun tag(id: Long, category: String) = withDb { db ->
        db.update("captured", ContentValues().apply { put("category", category) }, "id = ? AND status = 'new'", arrayOf(id.toString()))
        db.rawQuery("SELECT merchant FROM captured WHERE id = ?", arrayOf(id.toString())).use { c ->
            if (c.moveToFirst() && !c.isNull(0)) {
                db.insertWithOnConflict("merchant_category", null, ContentValues().apply {
                    put("merchant_key", merchantKey(c.getString(0)))
                    put("category", category)
                }, SQLiteDatabase.CONFLICT_REPLACE)
            }
        }
    }

    fun rememberedCategory(merchant: String?): String? = merchant?.let { m ->
        withDb { db ->
            db.rawQuery("SELECT category FROM merchant_category WHERE merchant_key = ?", arrayOf(merchantKey(m))).use { c ->
                if (c.moveToFirst()) c.getString(0) else null
            }
        }
    }

    fun dailyCategories(): List<String> = withDb { db ->
        db.rawQuery("SELECT value FROM kv WHERE key = 'settings'", null).use { c ->
            CaptureLogic.dailyCategoriesFrom(if (c.moveToFirst()) c.getString(0) else null)
        }
    } ?: emptyList()

    private companion object {
        const val TAG = "PocketCapCapture"
        const val ATTEMPTS = 3
        const val RETRY_WAIT_MS = 250L
        // Same normalisation as BudgetStore._merchantKey in Dart.
        fun merchantKey(m: String) = m.trim().lowercase().replace(Regex("""\s+"""), " ")
    }
}
