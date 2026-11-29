package com.gamestudio100.kisisel.wear

import android.app.Activity
import android.content.pm.ApplicationInfo
import android.graphics.Color
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.wear.tiles.TileService

/** Saat uygulaması: karodaki bilgilerin aynısı, büyük yazıyla. */
class MainActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Yalnız hata ayıklama derlemesinde: ekran görüntüsü/öykünücü için örnek veri.
        val debuggable = (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        if (debuggable && (intent.hasExtra("prayer") || intent.hasExtra("puzzle"))) {
            WatchStore.save(this, intent.getStringExtra("prayer"), intent.getStringExtra("puzzle"))
            TileService.getUpdater(this).requestUpdate(KisiselTileService::class.java)
        }
        setContentView(build())
    }

    private fun label(s: String, sp: Float, color: Int, bold: Boolean = false): TextView = TextView(this).apply {
        text = s
        setTextSize(TypedValue.COMPLEX_UNIT_SP, sp)
        setTextColor(color)
        gravity = Gravity.CENTER
        if (bold) setTypeface(typeface, android.graphics.Typeface.BOLD)
    }

    private fun build(): ScrollView {
        val now = System.currentTimeMillis()
        val prayer = WatchStore.prayer(this)
        val puzzle = WatchStore.puzzle(this)
        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            val pad = (resources.displayMetrics.widthPixels * 0.12f).toInt()
            setPadding(pad, pad, pad, pad)
        }
        val p = prayer?.at(now)
        val z = puzzle?.at(now)
        if (p == null && z == null) {
            col.addView(label(getString(R.string.app_name), 16f, KisiselTileService.ACCENT, bold = true))
            col.addView(label(getString(R.string.empty_hint), 14f, KisiselTileService.SUB))
        }
        if (p != null) {
            col.addView(label(prayer?.title ?: "", 14f, KisiselTileService.SUB))
            col.addView(label(p.big, 38f, KisiselTileService.FG, bold = true))
            col.addView(label(p.small, 13f, KisiselTileService.ACCENT))
        }
        if (z != null) {
            col.addView(label(puzzle?.title ?: "", 13f, KisiselTileService.SUB).apply { setPadding(0, 18, 0, 0) })
            col.addView(label(z.big, 26f, KisiselTileService.GOLD, bold = true))
            col.addView(label(z.small, 13f, KisiselTileService.SUB))
        }
        return ScrollView(this).apply {
            setBackgroundColor(Color.BLACK)
            isFillViewport = true
            addView(col)
        }
    }
}
