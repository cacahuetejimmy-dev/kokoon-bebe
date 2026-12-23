package fr.kokoonbebe.montre

import java.util.Calendar
import java.util.TimeZone
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Before
import org.junit.Test

class ModelTest {
    private val min = 60_000L

    @Before fun paris() = TimeZone.setDefault(TimeZone.getTimeZone("Europe/Paris"))

    private fun at(d: Int, h: Int, m: Int = 0) =
        Calendar.getInstance().apply { clear(); set(2026, Calendar.DECEMBER, d, h, m) }.timeInMillis

    @Test fun lit_l_etat_du_telephone() {
        val s = PhoneState.parse(
            """{"v":1,"kids":[{"id":"a","name":"Lou","sleepSince":null,
            "feed":{"since":5,"left":60000,"right":0,"side":"right","sideSince":10},
            "lastMeal":5,"lastDiaper":null,"lastMl":150,
            "picks":[{"at":9,"who":null,"place":"chez nounou","leave":3}],
            "rdvs":[{"at":9,"who":"Dr M"}],"doses":[]}],"done":["x"],"sentAt":1}""",
        )
        val k = s.kids.single()
        assertNull(k.sleepSince)
        assertEquals("right", k.feed!!.side)
        assertEquals(150, k.lastMl)
        assertNull(k.picks.single().who)
        assertEquals(setOf("x"), s.done)
        assertEquals("guest", PhoneState.parse("""{"v":1,"problem":"guest"}""").problem)
    }

    @Test fun phrases() {
        val now = at(23, 9)
        val papa = Pick(at(23, 17, 30), "Papa", "à la crèche", null)
        assertEquals("Ce soir, c’est Papa qui vient me chercher à la crèche à 17h30", pickText(papa, now))
        assertEquals(
            "Demain, c’est Papa qui vient me chercher à la crèche à 17h30",
            pickText(papa, at(22, 23, 50)),
        )
        assertEquals(
            "Aujourd’hui, on vient me chercher à la crèche à 12h05",
            pickText(papa.copy(at = at(23, 12, 5), who = null), now),
        )
        assertEquals("Samedi à 10h15", rdvText(Rdv(at(26, 10, 15), ""), now))
        assertEquals("31 déc. à 8h00", rdvText(Rdv(at(31, 8), ""), now))
        assertEquals("il y a 2 h 05", ago(now - 125 * min, now))
        assertEquals("4:07", clock(247_000))
    }

    @Test fun les_saisies_s_affichent_sans_attendre() {
        val k = Kid("a", "Lou")
        val t = at(23, 10)
        assertEquals(t, k.with(Entry.of("a", "sleepStart", t)).sleepSince)
        assertNull(k.copy(sleepSince = t).with(Entry.of("a", "sleepEnd", t + min)).sleepSince)
        val left = k.with(Entry.of("a", "breast", t, "side" to "left"))
        val right = left.with(Entry.of("a", "breast", t + 8 * min, "side" to "right"))
        assertEquals(8 * min, right.feed!!.total("left", t + 10 * min))
        assertEquals(2 * min, right.feed!!.total("right", t + 10 * min))
        val paused = right.with(Entry.of("a", "breastPause", t + 11 * min))
        assertEquals(3 * min, paused.feed!!.total("right", t + 60 * min))
        assertNull(paused.with(Entry.of("a", "breastEnd", t)).feed)
        assertEquals(180, k.with(Entry.of("a", "bottle", t, "ml" to 180)).lastMl)
    }
}
