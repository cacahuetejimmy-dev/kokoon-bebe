package fr.kokoonbebe.montre

import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import androidx.wear.watchface.complications.data.ComplicationType
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Tuile, cadran et mémoire, sur une vraie montre (émulée). */
@RunWith(AndroidJUnit4::class)
class SurfacesTest {
    private val context = InstrumentationRegistry.getInstrumentation().targetContext

    @Test fun raccourcis_du_cadran() {
        val now = System.currentTimeMillis()
        val pick = Pick(now + 3_600_000, "Maman", "à la crèche", null)
        for (t in listOf(ComplicationType.SMALL_IMAGE, ComplicationType.MONOCHROMATIC_IMAGE, ComplicationType.SHORT_TEXT)) {
            assertEquals(t, shortcutData(context, t)!!.type)
        }
        for (t in listOf(ComplicationType.SHORT_TEXT, ComplicationType.LONG_TEXT)) {
            assertEquals(t, pickupData(context, t, pick, now)!!.type)
            assertEquals(t, pickupData(context, t, null, now)!!.type)
            assertEquals(t, mealData(context, t, now - 7_000_000)!!.type)
            assertEquals(t, mealData(context, t, null)!!.type)
        }
    }

    @Test fun tuile() {
        val now = System.currentTimeMillis()
        assertNotNull(tileLayout(context, Ui(), now))
        assertNotNull(tileLayout(context, Ui(PhoneState.parse(Demo.state("day"))), now))
    }

    @Test fun saisie_gardee_jusqu_a_la_confirmation() {
        val store = Store.of(context)
        val now = System.currentTimeMillis()
        store.receive(Demo.state("day", now))
        val e = Entry.of("lou", "bottle", now, "ml" to 90)
        store.add(e)
        assertEquals(90, store.ui.value.kids.first { it.id == "lou" }.lastMl)
        // Une réponse sans confirmation ne l'efface pas.
        store.receive(Demo.state("day", now + 1))
        assertTrue(store.ui.value.pending.any { it.id == e.id })
        val done = Demo.state("day", now + 2).replace("\"done\":[]", "\"done\":[\"${e.id}\"]")
        store.receive(done)
        assertTrue(store.ui.value.pending.none { it.id == e.id })
    }
}
