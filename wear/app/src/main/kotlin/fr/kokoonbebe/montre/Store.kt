package fr.kokoonbebe.montre

import android.content.ComponentName
import android.content.Context
import android.net.Uri
import android.util.Log
import androidx.wear.tiles.TileService
import androidx.wear.watchface.complications.datasource.ComplicationDataSourceUpdateRequester
import com.google.android.gms.wearable.PutDataRequest
import com.google.android.gms.wearable.Wearable
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import org.json.JSONArray
import org.json.JSONObject

/** Ce que les écrans affichent : l'état du téléphone + les saisies en attente. */
data class Ui(
    val phone: PhoneState? = null,
    val pending: List<Entry> = emptyList(),
    val kidId: String? = null,
    /** null tant qu'on ne sait pas. */
    val connected: Boolean? = null,
) {
    val kids: List<Kid>
        get() = phone?.kids.orEmpty().map { k ->
            pending.filter { it.kid == k.id }.sortedBy { it.at }.fold(k, Kid::with)
        }
    val kid: Kid? get() = kids.firstOrNull { it.id == kidId } ?: kids.firstOrNull()
}

/**
 * Mémoire de la montre. Une saisie est gardée ici et partagée avec le
 * téléphone ; elle n'est oubliée que lorsqu'il confirme l'avoir enregistrée.
 */
class Store private constructor(private val context: Context) {
    private val prefs = context.getSharedPreferences("kokoon", Context.MODE_PRIVATE)
    private val _ui = MutableStateFlow(load())
    val ui: StateFlow<Ui> = _ui

    private fun load() = Ui(
        phone = prefs.getString("state", null)?.let {
            runCatching { PhoneState.parse(it) }.getOrNull()
        },
        pending = runCatching {
            val a = JSONArray(prefs.getString("pending", "[]"))
            (0 until a.length()).map { Entry(a.getJSONObject(it)) }
        }.getOrDefault(emptyList()),
        kidId = prefs.getString("kid", null),
    )

    private fun savePending(list: List<Entry>) {
        prefs.edit().putString("pending", JSONArray(list.map { it.data }).toString()).apply()
    }

    fun choose(kidId: String) {
        prefs.edit().putString("kid", kidId).apply()
        _ui.value = _ui.value.copy(kidId = kidId)
        refreshSurfaces()
    }

    @Synchronized
    fun add(entry: Entry) {
        val list = _ui.value.pending + entry
        savePending(list)
        _ui.value = _ui.value.copy(pending = list)
        send(entry)
        refreshSurfaces()
    }

    private fun send(entry: Entry) {
        val request = PutDataRequest.create("/kokoon/entry/${entry.id}")
            .setData(entry.data.toString().toByteArray())
            .setUrgent()
        Wearable.getDataClient(context).putDataItem(request)
            .addOnFailureListener { Log.w(TAG, "saisie gardée sur la montre", it) }
    }

    /** Réponse du téléphone : nouvel affichage, et saisies confirmées à oublier. */
    @Synchronized
    fun receive(text: String) {
        val state = runCatching { PhoneState.parse(text) }.getOrNull() ?: return
        // La même réponse relue ne doit pas effacer une saisie plus récente.
        val sentAt = JSONObject(text).optLong("sentAt")
        if (sentAt < prefs.getLong("sentAt", 0)) return
        val (known, waiting) = _ui.value.pending.partition { it.id in state.done }
        prefs.edit().putString("state", text).putLong("sentAt", sentAt).apply()
        savePending(waiting)
        _ui.value = _ui.value.copy(phone = state, pending = waiting, connected = true)
        for (e in known) {
            Wearable.getDataClient(context)
                .deleteDataItems(Uri.parse("wear://*/kokoon/entry/${e.id}"))
        }
        refreshSurfaces()
    }

    /** À l'ouverture : demande au téléphone un affichage tout frais. */
    fun refresh() {
        Wearable.getDataClient(context).getDataItems(Uri.parse("wear://*/kokoon/state"))
            .addOnSuccessListener { items ->
                try {
                    items.mapNotNull { it.data }.map { String(it) }
                        .maxByOrNull { runCatching { JSONObject(it).optLong("sentAt") }.getOrDefault(0) }
                        ?.let(::receive)
                } finally {
                    items.release()
                }
            }
        // Une saisie jamais partie (services Google indisponibles) repart ici.
        _ui.value.pending.forEach(::send)
        Wearable.getNodeClient(context).connectedNodes
            .addOnSuccessListener { nodes ->
                _ui.value = _ui.value.copy(connected = nodes.isNotEmpty())
                for (n in nodes) {
                    Wearable.getMessageClient(context)
                        .sendMessage(n.id, "/kokoon/refresh", ByteArray(0))
                }
            }
            .addOnFailureListener { _ui.value = _ui.value.copy(connected = false) }
    }

    private fun refreshSurfaces() {
        runCatching {
            TileService.getUpdater(context).requestUpdate(KokoonTileService::class.java)
            for (c in listOf(PickupComplication::class.java, LastMealComplication::class.java)) {
                ComplicationDataSourceUpdateRequester
                    .create(context, ComponentName(context, c))
                    .requestUpdateAll()
            }
        }.onFailure { Log.w(TAG, "tuile ou cadran non mis à jour", it) }
    }

    companion object {
        private const val TAG = "KokoonMontre"

        @Volatile private var instance: Store? = null

        fun of(context: Context): Store = instance ?: synchronized(this) {
            instance ?: Store(context.applicationContext).also { instance = it }
        }
    }
}
