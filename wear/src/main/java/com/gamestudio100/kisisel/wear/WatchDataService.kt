package com.gamestudio100.kisisel.wear

import androidx.wear.tiles.TileService
import com.google.android.gms.wearable.DataEvent
import com.google.android.gms.wearable.DataEventBuffer
import com.google.android.gms.wearable.DataMapItem
import com.google.android.gms.wearable.WearableListenerService

/** Telefonun gönderdiği widget verisini saklar ve karoyu yeniler. */
class WatchDataService : WearableListenerService() {
    override fun onDataChanged(events: DataEventBuffer) {
        var changed = false
        for (e in events) {
            if (e.type != DataEvent.TYPE_CHANGED || e.dataItem.uri.path != WatchData.PATH) continue
            val m = DataMapItem.fromDataItem(e.dataItem).dataMap
            WatchStore.save(this, m.getString("prayer"), m.getString("puzzle"))
            changed = true
        }
        if (changed) TileService.getUpdater(this).requestUpdate(KisiselTileService::class.java)
    }
}
