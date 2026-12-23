package fr.kokoonbebe.montre

import java.util.Calendar
import java.util.UUID
import org.json.JSONArray
import org.json.JSONObject

/** Qui vient chercher l'enfant, un jour donné. */
data class Pick(val at: Long, val who: String?, val place: String, val leave: Long?)

data class Rdv(val at: Long, val who: String)

data class Dose(val at: Long, val name: String)

/** Tétée en cours. [left] et [right] : durée déjà faite de chaque côté. */
data class Feed(
    val since: Long,
    val left: Long = 0,
    val right: Long = 0,
    val side: String? = null,
    val sideSince: Long? = null,
) {
    fun total(which: String, now: Long): Long =
        (if (which == "left") left else right) +
            if (side == which && sideSince != null) (now - sideSince).coerceAtLeast(0) else 0

    fun paused(at: Long) =
        copy(left = total("left", at), right = total("right", at), side = null, sideSince = null)
}

data class Kid(
    val id: String,
    val name: String,
    val sleepSince: Long? = null,
    val feed: Feed? = null,
    val lastMeal: Long? = null,
    val lastDiaper: Long? = null,
    val lastMl: Int? = null,
    val picks: List<Pick> = emptyList(),
    val rdvs: List<Rdv> = emptyList(),
    val doses: List<Dose> = emptyList(),
) {
    fun nextPick(now: Long) = picks.firstOrNull { it.at > now }
    fun nextRdv(now: Long) = rdvs.firstOrNull { it.at > now }

    /** Prochaine prise du jour, même un peu en retard (tant qu'elle n'est pas cochée). */
    fun nextDose(now: Long) = doses.firstOrNull { sameDay(it.at, now) }

    /** Affiche tout de suite une saisie, sans attendre la réponse du téléphone. */
    fun with(e: Entry): Kid = when (e.op) {
        "bottle" -> copy(lastMeal = latest(lastMeal, e.at), lastMl = e.data.optInt("ml"))
        "meal" -> copy(lastMeal = latest(lastMeal, e.at))
        "diaper" -> copy(lastDiaper = latest(lastDiaper, e.at))
        "sleepStart" -> if (sleepSince == null) copy(sleepSince = e.at) else this
        "sleepEnd" -> copy(sleepSince = null)
        "breast" -> {
            val side = e.data.optString("side")
            when {
                feed == null -> copy(
                    feed = Feed(e.at, side = side, sideSince = e.at),
                    lastMeal = latest(lastMeal, e.at),
                )
                feed.side == side -> this
                else -> copy(feed = feed.paused(e.at).copy(side = side, sideSince = e.at))
            }
        }
        "breastPause" -> copy(feed = feed?.paused(e.at))
        "breastEnd" -> copy(feed = null)
        else -> this
    }
}

private fun latest(a: Long?, b: Long) = maxOf(a ?: 0, b)

/** Une saisie faite sur la montre, à enregistrer par le téléphone. */
class Entry(val data: JSONObject) {
    val id: String get() = data.getString("id")
    val kid: String get() = data.getString("kid")
    val op: String get() = data.getString("op")
    val at: Long get() = data.getLong("at")

    companion object {
        fun of(kid: String, op: String, at: Long, vararg extra: Pair<String, Any>) = Entry(
            JSONObject()
                .put("id", UUID.randomUUID().toString())
                .put("kid", kid)
                .put("op", op)
                .put("at", at)
                .also { o -> extra.forEach { (k, v) -> o.put(k, v) } },
        )
    }
}

/** Ce que le téléphone a envoyé (voir lib/features/watch/watch_logic.dart). */
data class PhoneState(
    val kids: List<Kid> = emptyList(),
    val done: Set<String> = emptySet(),
    /** signedOut : pas connecté sur le téléphone ; guest : compte nounou. */
    val problem: String? = null,
) {
    companion object {
        fun parse(text: String): PhoneState {
            val o = JSONObject(text)
            return PhoneState(
                kids = o.optJSONArray("kids").objects().map(::kid),
                done = o.optJSONArray("done").let { a ->
                    if (a == null) emptySet() else (0 until a.length()).map(a::getString).toSet()
                },
                problem = o.text("problem"),
            )
        }

        private fun kid(o: JSONObject) = Kid(
            id = o.getString("id"),
            name = o.text("name") ?: "Bébé",
            sleepSince = o.long("sleepSince"),
            feed = o.optJSONObject("feed")?.let {
                Feed(
                    since = it.getLong("since"),
                    left = it.optLong("left"),
                    right = it.optLong("right"),
                    side = it.text("side"),
                    sideSince = it.long("sideSince"),
                )
            },
            lastMeal = o.long("lastMeal"),
            lastDiaper = o.long("lastDiaper"),
            lastMl = o.long("lastMl")?.toInt(),
            picks = o.optJSONArray("picks").objects().map {
                Pick(it.getLong("at"), it.text("who"), it.text("place") ?: "", it.long("leave"))
            },
            rdvs = o.optJSONArray("rdvs").objects().map {
                Rdv(it.getLong("at"), it.text("who") ?: "Pédiatre")
            },
            doses = o.optJSONArray("doses").objects().map {
                Dose(it.getLong("at"), it.text("name") ?: "Traitement")
            },
        )

        private fun JSONArray?.objects() =
            if (this == null) emptyList() else (0 until length()).map(::getJSONObject)
        private fun JSONObject.long(k: String) = if (isNull(k)) null else getLong(k)
        private fun JSONObject.text(k: String) = if (isNull(k)) null else getString(k)
    }
}

// ----- Phrases -----

private val DAYS = listOf("dimanche", "lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi")
private val MONTHS = listOf(
    "janv.", "févr.", "mars", "avril", "mai", "juin",
    "juil.", "août", "sept.", "oct.", "nov.", "déc.",
)

private fun cal(ms: Long) = Calendar.getInstance().apply { timeInMillis = ms }

private fun midnight(ms: Long) = cal(ms).apply {
    set(Calendar.HOUR_OF_DAY, 12)
    set(Calendar.MINUTE, 0)
    set(Calendar.SECOND, 0)
    set(Calendar.MILLISECOND, 0)
}.timeInMillis

/** Jours entre deux dates (midi à midi, pour ignorer les changements d'heure). */
fun daysFrom(now: Long, at: Long): Int =
    Math.round((midnight(at) - midnight(now)) / 86_400_000.0).toInt()

fun sameDay(a: Long, b: Long) = daysFrom(a, b) == 0

fun hour(ms: Long): String = cal(ms).let {
    "${it[Calendar.HOUR_OF_DAY]}h${it[Calendar.MINUTE].toString().padStart(2, '0')}"
}

fun day(ms: Long, now: Long): String = when (daysFrom(now, ms)) {
    0 -> "Aujourd’hui"
    1 -> "Demain"
    in 2..6 -> DAYS[cal(ms)[Calendar.DAY_OF_WEEK] - 1].replaceFirstChar(Char::uppercase)
    else -> cal(ms).let { "${it[Calendar.DAY_OF_MONTH]} ${MONTHS[it[Calendar.MONTH]]}" }
}

/** « Ce soir, c'est Papa qui vient me chercher à la crèche à 17h30. » */
fun pickText(p: Pick, now: Long): String {
    val whenText = when {
        !sameDay(p.at, now) -> day(p.at, now)
        cal(p.at)[Calendar.HOUR_OF_DAY] >= 16 -> "Ce soir"
        else -> "Aujourd’hui"
    }
    return "$whenText, ${if (p.who == null) "on" else "c’est ${p.who} qui"} vient me chercher " +
        "${p.place} à ${hour(p.at)}"
}

fun rdvText(r: Rdv, now: Long) = "${day(r.at, now)} à ${hour(r.at)}"

fun ago(from: Long, now: Long): String {
    val min = ((now - from) / 60_000).coerceAtLeast(0)
    return when {
        min < 1 -> "à l’instant"
        min < 60 -> "il y a $min min"
        min < 24 * 60 -> "il y a ${min / 60} h ${(min % 60).toString().padStart(2, '0')}"
        else -> "il y a ${min / 1440} j"
    }
}

fun clock(ms: Long): String = "${ms / 60_000}:${(ms / 1000 % 60).toString().padStart(2, '0')}"
