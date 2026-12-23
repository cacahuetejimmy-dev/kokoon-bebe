package fr.kokoonbebe.montre

import android.content.Context
import java.util.Calendar
import org.json.JSONArray
import org.json.JSONObject

/** Données d'exemple pour les essais sur émulateur : bébé « Lou ». */
internal object Demo {
    private const val MIN = 60_000L

    fun state(kind: String, now: Long = System.currentTimeMillis()): String {
        fun at(days: Int, h: Int, m: Int) = Calendar.getInstance().apply {
            timeInMillis = now
            add(Calendar.DAY_OF_MONTH, days)
            set(Calendar.HOUR_OF_DAY, h)
            set(Calendar.MINUTE, m)
            set(Calendar.SECOND, 0)
        }.timeInMillis
        val lou = JSONObject()
            .put("id", "lou")
            .put("name", "Lou")
            .put("sleepSince", if (kind == "sleep") now - 47 * MIN else JSONObject.NULL)
            .put(
                "feed",
                if (kind == "feed") {
                    JSONObject().put("since", now - 12 * MIN).put("left", 8 * MIN).put("right", 0)
                        .put("side", "right").put("sideSince", now - 4 * MIN)
                } else {
                    JSONObject.NULL
                },
            )
            .put("lastMeal", now - 130 * MIN)
            .put("lastDiaper", now - 55 * MIN)
            .put("lastMl", 150)
            .put(
                "picks",
                JSONArray()
                    .put(pick(at(0, 17, 30), "Papa"))
                    .put(pick(at(1, 17, 30), "Maman")),
            )
            .put("rdvs", JSONArray().put(JSONObject().put("at", at(12, 10, 15)).put("who", "Dr Martin")))
            .put("doses", JSONArray().put(JSONObject().put("at", at(0, 19, 0)).put("name", "Vitamine D")))
        val tom = JSONObject().put("id", "tom").put("name", "Tom")
        return JSONObject().put("v", 1).put("kids", JSONArray().put(lou).put(tom))
            .put("done", JSONArray()).put("sentAt", now).toString()
    }

    private fun pick(at: Long, who: String) = JSONObject().put("at", at).put("who", who)
        .put("place", "à la crèche").put("leave", at - 40 * MIN)

    fun load(context: Context, kind: String) = Store.of(context).receive(state(kind))
}
