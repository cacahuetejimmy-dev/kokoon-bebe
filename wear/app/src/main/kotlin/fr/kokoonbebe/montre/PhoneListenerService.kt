package fr.kokoonbebe.montre

import com.google.android.gms.wearable.DataEvent
import com.google.android.gms.wearable.DataEventBuffer
import com.google.android.gms.wearable.WearableListenerService

/** Réveillé quand le téléphone envoie un nouvel état, même appli fermée. */
class PhoneListenerService : WearableListenerService() {
    override fun onDataChanged(events: DataEventBuffer) {
        for (e in events) {
            if (e.type != DataEvent.TYPE_CHANGED) continue
            e.dataItem.data?.let { Store.of(this).receive(String(it)) }
        }
    }
}
