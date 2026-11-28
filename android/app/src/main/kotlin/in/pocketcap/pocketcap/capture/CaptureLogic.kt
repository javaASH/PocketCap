package `in`.pocketcap.pocketcap.capture

import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.math.abs

/** How the capture receivers reach the rest of the app. Free of Android classes. */
object CaptureEvents {
    /** Queue writes run here, off the main thread and one at a time, so an SMS and an app
     *  notification for the same payment never race each other into the database. */
    val executor: ExecutorService = Executors.newSingleThreadExecutor()

    /** Set by MainActivity while a Flutter engine is alive: tells Dart to reload the To-tag list. */
    @Volatile
    var onChanged: (() -> Unit)? = null
}

/** Decisions for captured payments, kept free of Android classes so they can be unit-tested. */
object CaptureLogic {
    /** An SMS and an app notification for the same payment usually arrive within a minute or two. */
    const val DUPLICATE_WINDOW_MS = 3 * 60_000L

    fun isDuplicate(amountPaise: Long, atMs: Long, recent: List<Pair<Long, Long>>): Boolean =
        recent.any { (amount, at) -> amount == amountPaise && abs(atMs - at) <= DUPLICATE_WINDOW_MS }

    /** Two category buttons for the notification: the merchant's remembered one first, then daily ones. */
    fun promptCategories(remembered: String?, daily: List<String>): List<String> =
        (listOfNotNull(remembered) + daily).distinct().take(2).ifEmpty { listOf("other") }

    // Read with a regex because Android's org.json is not available in local unit tests.
    fun dailyCategoriesFrom(settingsJson: String?): List<String> {
        val list = settingsJson?.let { Regex(""""dailyCategories"\s*:\s*\[([^\]]*)]""").find(it) } ?: return emptyList()
        return Regex(""""([^"]+)"""").findAll(list.groupValues[1]).map { it.groupValues[1] }.toList()
    }

    // Same ids, icons and labels as lib/budget/categories.dart.
    private val labels = mapOf(
        "coffee" to "☕ Coffee", "food" to "🍛 Food", "commute" to "🚕 Commute", "movies" to "🎬 Movies",
        "shopping" to "🛍️ Shopping", "other" to "✏️ Other", "groceries" to "🧺 Groceries", "bills" to "💡 Bills",
        "health" to "💊 Health",
    )

    fun label(category: String): String = labels[category] ?: category

    /** ₹ with Indian grouping, rounded to whole rupees (matches formatInr in lib/budget/money.dart). */
    fun formatInr(paise: Long): String {
        val digits = ((abs(paise) + 50) / 100).toString()
        if (digits.length <= 3) return "₹$digits"
        val head = digits.dropLast(3)
        val grouped = head.reversed().chunked(2).joinToString(",").reversed()
        return "₹$grouped,${digits.takeLast(3)}"
    }
}
