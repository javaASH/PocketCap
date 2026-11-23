package `in`.pocketcap.pocketcap.capture

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class CaptureLogicTest {
    private val min = 60_000L

    // One payment often arrives twice: the bank SMS and the GPay/PhonePe notification.
    @Test fun sameAmountWithinThreeMinutesIsADuplicate() =
        assertTrue(CaptureLogic.isDuplicate(18000, 10 * min, listOf(18000L to 8 * min)))

    @Test fun sameAmountAfterThreeMinutesIsANewPayment() =
        assertFalse(CaptureLogic.isDuplicate(18000, 10 * min, listOf(18000L to 6 * min)))

    @Test fun differentAmountIsANewPayment() =
        assertFalse(CaptureLogic.isDuplicate(18000, 10 * min, listOf(18100L to 10 * min)))

    @Test fun nothingRecentIsANewPayment() = assertFalse(CaptureLogic.isDuplicate(18000, 10 * min, emptyList()))

    @Test fun promptOffersTheRememberedCategoryFirst() =
        assertEquals(listOf("food", "coffee"), CaptureLogic.promptCategories("food", listOf("coffee", "food", "commute")))

    @Test fun promptWithoutMemoryOffersTheFirstTwoDailyCategories() =
        assertEquals(listOf("coffee", "food"), CaptureLogic.promptCategories(null, listOf("coffee", "food", "commute")))

    @Test fun promptWithNoDailyCategoriesFallsBackToOther() =
        assertEquals(listOf("other"), CaptureLogic.promptCategories(null, emptyList()))

    @Test fun readsDailyCategoriesFromSavedSettings() = assertEquals(
        listOf("commute", "food"),
        CaptureLogic.dailyCategoriesFrom("""{"incomePaise":3000000,"dailyCategories":["commute", "food"],"payDay":1}"""))

    @Test fun unreadableSettingsGiveNoCategories() {
        assertEquals(emptyList<String>(), CaptureLogic.dailyCategoriesFrom(null))
        assertEquals(emptyList<String>(), CaptureLogic.dailyCategoriesFrom("not json"))
    }

    @Test fun rupeesWithIndianGrouping() {
        assertEquals("₹180", CaptureLogic.formatInr(18000))
        assertEquals("₹1,250", CaptureLogic.formatInr(125000))
        assertEquals("₹1,00,00,000", CaptureLogic.formatInr(1_000_000_000))
        assertEquals("₹151", CaptureLogic.formatInr(15050))
    }

    @Test fun labelsForTheNotificationButtons() {
        assertEquals("☕ Coffee", CaptureLogic.label("coffee"))
        assertEquals("unknown", CaptureLogic.label("unknown"))
    }
}
