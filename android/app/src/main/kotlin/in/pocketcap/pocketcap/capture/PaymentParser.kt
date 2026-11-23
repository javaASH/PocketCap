package `in`.pocketcap.pocketcap.capture

import java.math.BigDecimal
import java.math.RoundingMode

enum class Source { SMS, GPAY, PHONEPE, PAYTM }

/** One payment read from a bank SMS or a payment app's notification. The message text itself is never kept. */
data class Payment(val amountPaise: Long, val merchant: String?, val isDebit: Boolean, val source: Source)

/**
 * Turns bank SMS and payment-app notifications into payments. Anything it does not recognise
 * returns null: a missed payment can be added by hand, a wrong one would mislead the user.
 */
object PaymentParser {
    private val opts = setOf(RegexOption.IGNORE_CASE)
    private const val NUM = """(\d[\d,]*(?:\.\d{1,2})?)"""
    private const val CUR = """(?:Rs\.?|INR|₹)\s*"""

    private val otp = Regex("""\b(?:is|as) your (?:OTP|one[ -]time password|verification code)\b|\bOTP\s*(?:is|:)\s*\d""", opts)
    // "Dr"/"Cr" are how some banks (e.g. Union Bank) write debit/credit; whole words only.
    private val debitWord = Regex("""\b(?:debited|spent|paid|sent|withdrawn|purchase|Dr)\b""", opts)
    private val creditWord = Regex("""\b(?:credited|received|deposited|refunded|Cr)\b""", opts)
    private val currencyAmount = Regex("$CUR$NUM", opts)
    private val bareDebitAmount = Regex("""debited by\s*$NUM""", opts)

    /** Merchant patterns, most specific first. Each captures the merchant in group 1. */
    private val smsMerchant = listOf(
        Regex("""\bF[vr]\.\s*([^,\n]+?)\s*(?:,|\bBal\b|$)""", opts),   // Union Bank: "Fv.Prern," (favouring) / "Fr.Rahul," (from)
        Regex("""trf to (.+?)\s+Ref""", opts),                       // SBI: "trf to UBER INDIA Refno"
        Regex("""to VPA\s+([\w.\-]+@[\w.\-]+)""", opts),             // HDFC: "to VPA name@bank"
        Regex(""";\s*([^;.]+?)\s+credited""", opts),                  // ICICI: "; SWIGGY credited"
        Regex("""UPI/P2[AM]/\d+/([^\n/]+)""", opts),                  // Axis: "UPI/P2M/123/CHAI POINT"
        Regex("""Info:?\s*(?:UPI|POS|IMPS|NEFT|ECOM)/([^/\n.]+)""", opts), // HDFC/ICICI: "Info: UPI/AMAZON/..", "Info: POS/FLIPKART."
        Regex("""\bat\s+(.+?)\s+on\b""", opts),                       // cards: "At MYNTRA On"
        Regex("""\bto\s+([\w.\-]+@[\w.\-]+)""", opts),                // any "to name@bank"
    )

    fun parseSms(body: String): Payment? {
        if (otp.containsMatchIn(body)) return null
        val debitAt = debitWord.find(body)?.range?.first
        val creditAt = creditWord.find(body)?.range?.first
        if (debitAt == null && creditAt == null) return null // promos, balance alerts, everything else
        // "A/c debited ...; SHOP credited" is a debit: whichever word comes first decides.
        val isDebit = debitAt != null && (creditAt == null || debitAt < creditAt)

        val amount = (currencyAmount.find(body) ?: bareDebitAmount.find(body))?.groupValues?.get(1)?.let(::toPaise)
        if (amount == null || amount <= 0) return null

        val merchant = smsMerchant.firstNotNullOfOrNull { it.find(body)?.groupValues?.get(1) }?.let(::clean)
        return Payment(amount, merchant, isDebit, Source.SMS)
    }

    private val apps = mapOf(
        "com.google.android.apps.nbu.paisa.user" to Source.GPAY,
        "com.phonepe.app" to Source.PHONEPE,
        "net.one97.paytm" to Source.PAYTM,
    )
    private val appPaid = listOf(
        Regex("""(?:you\s+)?(?:paid|sent)\s+$CUR$NUM\s+to\s+(.+)""", opts), // "Paid ₹85 to Rapido"
        Regex("""$CUR$NUM\s+(?:paid|sent)\s+to\s+(.+)""", opts),            // "₹180 paid to Third Wave Coffee"
    )
    private val appReceived = Regex("""(?:received|got)\s+$CUR$NUM\s+from\s+(.+)""", opts)

    fun parseAppNotification(packageName: String, title: String?, text: String?): Payment? {
        val source = apps[packageName] ?: return null
        val lines = listOfNotNull(title, text).flatMap { it.lines() }
        for (line in lines) {
            appPaid.firstNotNullOfOrNull { it.find(line) }?.let { m ->
                val paise = toPaise(m.groupValues[1]) ?: return@let
                if (paise > 0) return Payment(paise, clean(m.groupValues[2]), true, source)
            }
            appReceived.find(line)?.let { m ->
                val paise = toPaise(m.groupValues[1]) ?: return@let
                if (paise > 0) return Payment(paise, clean(m.groupValues[2]), false, source)
            }
        }
        return null // requests, reminders, offers
    }

    private fun toPaise(raw: String): Long? = try {
        BigDecimal(raw.replace(",", "")).movePointRight(2).setScale(0, RoundingMode.HALF_UP).longValueExact()
    } catch (_: Exception) {
        null
    }

    private fun clean(raw: String): String? =
        raw.replace(Regex("""\s+"""), " ").trim().trimEnd('.', ',', ';', ':', '!').removeSuffix(" successfully").trim()
            .take(40).ifEmpty { null }
}
