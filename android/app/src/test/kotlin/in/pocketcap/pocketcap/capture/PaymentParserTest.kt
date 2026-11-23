package `in`.pocketcap.pocketcap.capture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Sample messages are realistic approximations of common Indian bank / UPI formats, not copies of
 * real messages. Add the user's real (redacted) SMS here as they come in.
 */
class PaymentParserTest {

    private fun debit(sms: String, paise: Long, merchant: String?) {
        val p = PaymentParser.parseSms(sms)
        requireNotNull(p) { "should parse: $sms" }
        assertTrue("should be a debit: $sms", p.isDebit)
        assertEquals(paise, p.amountPaise)
        assertEquals(merchant, p.merchant)
        assertEquals(Source.SMS, p.source)
    }

    // --- Bank SMS: debits -------------------------------------------------------------------

    @Test fun hdfcUpiToVpa() = debit(
        "Rs.180.00 debited from a/c **1234 on 14-11-26 to VPA thirdwave.coffee@okhdfcbank (UPI Ref No 432112345678). Not you? Call 18002586161 to report",
        18000, "thirdwave.coffee@okhdfcbank")

    @Test fun sbiUpiTrfTo() = debit(
        "Dear UPI user A/C X1234 debited by 240.0 on date 14Nov26 trf to UBER INDIA Refno 432198765432. If not u? call 1800111109. -SBI",
        24000, "UBER INDIA")

    @Test fun iciciDebitedForWithCommaAndPaise() = debit(
        "ICICI Bank Acct XX234 debited for Rs 1,250.50 on 14-Nov-26; SWIGGY credited. UPI:432100001111. Call 18002662 for dispute. SMS BLOCK 234 to 9215676766.",
        125050, "SWIGGY")

    @Test fun hdfcCardSpentAt() = debit(
        "Spent Rs.899 On HDFC Bank Card 1234 At MYNTRA On 2026-11-14:13:45:10.Not You? To Block+Reissue Call 18002586161",
        89900, "MYNTRA")

    @Test fun axisUpiP2mMultiline() = debit(
        "INR 60.00 debited\nA/c no. XX1234\n14-11-26, 09:15:22\nUPI/P2M/432155556666/CHAI POINT\nNot you? SMS BLOCKUPI Cust ID to 919951860002\nAxis Bank",
        6000, "CHAI POINT")

    @Test fun kotakSentTo() = debit(
        "Sent Rs.85.00 from Kotak Bank AC X1234 to rapido@ybl on 14-11-26.UPI Ref 432177778888. Not you, https://kotak.com/KBANKT/Fraud",
        8500, "rapido@ybl")

    @Test fun rupeeSymbolIndianGroupingNoMerchant() = debit(
        "₹1,05,000 debited from A/c XX1234 for EMI on 05-11-26. Avl bal Rs.12,000.00",
        10500000, null)

    // --- Samples provided by the founder (fictional, but in the shape their banks use) -------

    @Test fun user01HdfcInfoUpi() = debit(
        "HDFCBK: Rs.450.00 debited from A/c XX1234\non 14-Nov-26. Info: UPI/AMAZON/XXXX.\nAvail Bal: Rs.12500.50.",
        45000, "AMAZON")

    @Test fun user03SbiDebitedByRsThroughUpi() = debit(
        "Your A/c XX1234 debited by Rs.750.00\non 14-11-26 through UPI. Ref No XXXXXXXX.",
        75000, null)

    @Test fun user05IciciInfoPos() = debit(
        "ICICI Bank Acct XX1234 debited INR 1,299.00\non 14-Nov-26; Info: POS/FLIPKART.\nAvailable Bal INR 25,600.00.",
        129900, "FLIPKART")

    @Test fun user07AxisCardSpentAt() = debit(
        "INR 350.00 spent on your Axis Bank Card\nXX1234 at SWIGGY on 14-11-26.",
        35000, "SWIGGY")

    @Test fun user09PnbIsDebitedBy() = debit(
        "PNB: Your A/c XX1234 is debited by\nRs.1,500.00 on 14-11-26 through UPI.",
        150000, null)

    @Test fun user10KotakSpentUsingCardAt() = debit(
        "Rs.999.00 spent using Kotak Debit Card\nXX1234 at NETFLIX on 14-Nov-26.",
        99900, "NETFLIX")

    // REAL message from the founder's Union Bank account (₹1 UPI to a friend, 16-11-26). Missed before
    // this test: "Dr" was not recognised as a debit.
    @Test fun realUnionBankDrFv() = debit(
        "Union Bank of India A/c*5891 Dr Rs1.00 on 16-11-26 11:40 by MB 618281711068 Fv.Prern, Bal Rs47 Not U?Call 18002333/SMS BLOCK 5891 to 8879635472",
        100, "Prern")

    // Assumed mirror of the real Dr message ("Cr" for money in); replace with a real one when available.
    @Test fun unionBankCrIsACredit() {
        val p = PaymentParser.parseSms("Union Bank of India A/c*5891 Cr Rs500.00 on 16-11-26 12:10 by MB 618281711099 Fr.Rahul, Bal Rs547")
        requireNotNull(p)
        assertFalse(p.isDebit)
        assertEquals(50000L, p.amountPaise)
    }

    // "Dr" must be a whole word: words like "Dear" or "Drive" are not debits.
    @Test fun drInsideAWordIsNotADebit() =
        assertNull(PaymentParser.parseSms("Dear Customer, Drive safe! Win Rs.500 cashback on fuel this weekend."))

    @Test fun userCreditsAreNotDebits() {
        val credits = mapOf(
            "HDFCBK: Rs.2,500.00 credited to A/c\nXX1234 on 14-Nov-26. Info: UPI/RAHUL/XXXX." to 250000L,
            "Dear Customer, Your A/c XX1234 credited\nwith Rs.5,000.00 on 14-11-26." to 500000L,
            "INR 800.00 credited to your ICICI Bank\nA/c XX1234 on 14-Nov-26 via UPI." to 80000L,
            "INR 2,000.00 credited to Axis Bank\nA/c XX1234 on 14-11-26." to 200000L,
        )
        for ((sms, paise) in credits) {
            val p = PaymentParser.parseSms(sms)
            requireNotNull(p) { "should parse: $sms" }
            assertFalse("should be a credit: $sms", p.isDebit)
            assertEquals(paise, p.amountPaise)
        }
    }

    // --- Bank SMS: credits are recognised but marked as credits -----------------------------

    @Test fun salaryCreditIsNotADebit() {
        val p = PaymentParser.parseSms("Rs.30,000.00 credited to a/c XX1234 on 07-11-26 by NEFT from ACME PVT LTD. Avl bal Rs.31,250.00")
        requireNotNull(p)
        assertFalse(p.isDebit)
        assertEquals(3000000L, p.amountPaise)
    }

    // --- Bank SMS: things that must be ignored ----------------------------------------------

    @Test fun otpIsIgnored() = assertNull(
        PaymentParser.parseSms("123456 is your OTP for txn of Rs.500.00 at AMAZON on HDFC Bank Card 1234. Do not share it with anyone."))

    @Test fun promoIsIgnored() = assertNull(
        PaymentParser.parseSms("Get flat 50% off up to Rs.200 on your next order! Use code SAVE50. T&C apply"))

    @Test fun balanceAlertIsIgnored() = assertNull(
        PaymentParser.parseSms("Your a/c XX1234 balance is Rs.12,345.67 as on 14-11-26. Download our app for more."))

    @Test fun zeroAmountIsIgnored() = assertNull(PaymentParser.parseSms("Rs.0.00 debited from a/c XX1234 for verification"))

    // --- Payment app notifications ----------------------------------------------------------

    private fun app(pkg: String, title: String?, text: String?, paise: Long, merchant: String, source: Source) {
        val p = PaymentParser.parseAppNotification(pkg, title, text)
        requireNotNull(p) { "should parse: $title / $text" }
        assertTrue(p.isDebit)
        assertEquals(paise, p.amountPaise)
        assertEquals(merchant, p.merchant)
        assertEquals(source, p.source)
    }

    @Test fun gpayPaidTo() = app(GPAY, "₹180 paid to Third Wave Coffee", null, 18000, "Third Wave Coffee", Source.GPAY)

    @Test fun gpayYouPaidInText() = app(GPAY, "Payment successful", "You paid ₹1,250.50 to Swiggy", 125050, "Swiggy", Source.GPAY)

    @Test fun phonepePaidTo() = app(PHONEPE, "Paid ₹85 to Rapido", "Payment successful", 8500, "Rapido", Source.PHONEPE)

    @Test fun paytmPaidRs() = app(PAYTM, "Paid Rs.320 to Swiggy", null, 32000, "Swiggy", Source.PAYTM)

    @Test fun appReceivedIsACredit() {
        val p = PaymentParser.parseAppNotification(GPAY, "Received ₹500 from Rahul", null)
        requireNotNull(p)
        assertFalse(p.isDebit)
    }

    @Test fun appRequestOrReminderIsIgnored() {
        assertNull(PaymentParser.parseAppNotification(GPAY, "Rahul requested ₹500", "Tap to pay"))
        assertNull(PaymentParser.parseAppNotification(PHONEPE, "Pay ₹499 for your electricity bill", "Due tomorrow"))
    }

    @Test fun otherAppsAreIgnored() =
        assertNull(PaymentParser.parseAppNotification("com.whatsapp", "Paid ₹180 to Third Wave Coffee", null))

    private companion object {
        const val GPAY = "com.google.android.apps.nbu.paisa.user"
        const val PHONEPE = "com.phonepe.app"
        const val PAYTM = "net.one97.paytm"
    }
}
