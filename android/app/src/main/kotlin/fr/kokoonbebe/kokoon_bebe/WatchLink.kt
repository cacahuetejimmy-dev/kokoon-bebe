package fr.kokoonbebe.kokoon_bebe

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log
import com.google.android.gms.tasks.Tasks
import com.google.android.gms.wearable.DataClient
import com.google.android.gms.wearable.DataEvent
import com.google.android.gms.wearable.DataEventBuffer
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.PutDataRequest
import com.google.android.gms.wearable.Wearable
import com.google.android.gms.wearable.WearableListenerService
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import java.util.concurrent.TimeUnit
import kotlin.concurrent.thread
import org.json.JSONArray
import org.json.JSONObject

private const val TAG = "KokoonMontre"

/**
 * Lien avec la montre. Chaque saisie de la montre est un objet partagé
 * `/kokoon/entry/<id>` : il attend tout seul si le téléphone est loin.
 * Le code Dart (lib/features/watch/) enregistre et répond par `/kokoon/state`.
 */
internal object WatchLink {
    private fun prefs(context: Context) = HomeWidgetPlugin.getData(context)

    private fun done(context: Context): JSONArray =
        runCatching { JSONArray(prefs(context).getString("kk_watch_done", "[]")) }
            .getOrDefault(JSONArray())

    /** Relève les saisies pas encore enregistrées. Renvoie leur nombre. */
    @Synchronized
    fun collect(context: Context): Int {
        val doneArray = done(context)
        val known = (0 until doneArray.length()).map { doneArray.optString(it) }.toSet()
        val waiting = JSONArray()
        val uri = Uri.parse("wear://*/kokoon/entry")
        val items = Tasks.await(
            Wearable.getDataClient(context).getDataItems(uri, DataClient.FILTER_PREFIX),
            10, TimeUnit.SECONDS,
        )
        try {
            for (item in items) {
                val json = runCatching { JSONObject(String(item.data ?: ByteArray(0))) }.getOrNull()
                if (json != null && json.optString("id") !in known) waiting.put(json)
            }
        } finally {
            items.release()
        }
        prefs(context).edit().putString("kk_watch_inbox", waiting.toString()).commit()
        return waiting.length()
    }

    /** Lance le code Dart qui enregistre les saisies et recalcule l'affichage. */
    fun wake(context: Context) {
        HomeWidgetBackgroundIntent
            .getBroadcast(context, Uri.parse("kokoon://watch"), "watch")
            .send()
    }

    /** Envoie à la montre le dernier état calculé par Dart. */
    fun publish(context: Context) {
        val text = prefs(context).getString("kk_watch_state", null) ?: return
        val state = JSONObject(text)
            .put("done", done(context))
            .put("sentAt", System.currentTimeMillis())
        val request = PutDataRequest.create("/kokoon/state")
            .setData(state.toString().toByteArray())
            .setUrgent()
        Tasks.await(Wearable.getDataClient(context).putDataItem(request), 10, TimeUnit.SECONDS)
        Log.i(TAG, "état envoyé à la montre")
    }
}

/** Réveillé par Android quand la montre envoie une saisie ou s'ouvre. */
class WatchListenerService : WearableListenerService() {
    override fun onDataChanged(events: DataEventBuffer) {
        if (events.any { it.type == DataEvent.TYPE_CHANGED }) handle()
    }

    override fun onMessageReceived(event: MessageEvent) = handle()

    private fun handle() {
        try {
            WatchLink.collect(this)
            WatchLink.wake(this)
        } catch (e: Exception) {
            // La saisie reste sur la montre et repartira à la prochaine occasion.
            Log.w(TAG, "saisie de la montre remise à plus tard", e)
        }
    }
}

/** Travail court hors du fil principal, sans bloquer Android. */
private fun BroadcastReceiver.background(work: () -> Unit) {
    val pending = goAsync()
    thread {
        try {
            work()
        } catch (e: Exception) {
            // Téléphone sans montre ou sans services Google : rien à faire.
            Log.i(TAG, "montre injoignable : ${e.message}")
        } finally {
            pending.finish()
        }
    }
}

/** Appelé par Dart : l'état a changé, à envoyer à la montre. */
class WatchPublishReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext
        background { WatchLink.publish(app) }
    }
}

/** Appelé par Dart à l'ouverture : reste-t-il des saisies en attente ? */
class WatchCollectReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext
        background { if (WatchLink.collect(app) > 0) WatchLink.wake(app) }
    }
}
