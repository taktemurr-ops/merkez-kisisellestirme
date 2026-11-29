package com.gamestudio100.kisisel.wear

import androidx.wear.protolayout.ActionBuilders
import androidx.wear.protolayout.ColorBuilders.argb
import androidx.wear.protolayout.DimensionBuilders.dp
import androidx.wear.protolayout.DimensionBuilders.expand
import androidx.wear.protolayout.DimensionBuilders.sp
import androidx.wear.protolayout.LayoutElementBuilders
import androidx.wear.protolayout.ModifiersBuilders
import androidx.wear.protolayout.ResourceBuilders
import androidx.wear.protolayout.TimelineBuilders
import androidx.wear.tiles.RequestBuilders
import androidx.wear.tiles.TileBuilders
import androidx.wear.tiles.TileService
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture

/**
 * Karo: üstte sıradaki namaz vakti (şehir, saat, vakit adı · kıble), altta
 * günün bulmacası (dört sayı ve seri). Çizelgedeki her değişim anı için ayrı
 * zaman çizelgesi girdisi vardır; telefon bağlı olmasa da vakit kendiliğinden
 * ilerler. Dokununca saat uygulaması açılır.
 */
class KisiselTileService : TileService() {

    override fun onTileRequest(requestParams: RequestBuilders.TileRequest): ListenableFuture<TileBuilders.Tile> {
        val prayer = WatchStore.prayer(this)
        val puzzle = WatchStore.puzzle(this)
        val now = System.currentTimeMillis()
        val points = WatchData.changePoints(listOf(prayer, puzzle), now)
        val timeline = TimelineBuilders.Timeline.Builder()
        for (i in points.indices) {
            val start = points[i]
            val validity = TimelineBuilders.TimeInterval.Builder().setStartMillis(if (i == 0) 0 else start)
            if (i + 1 < points.size) validity.setEndMillis(points[i + 1])
            timeline.addTimelineEntry(
                TimelineBuilders.TimelineEntry.Builder()
                    .setValidity(validity.build())
                    .setLayout(LayoutElementBuilders.Layout.Builder().setRoot(layout(prayer, puzzle, start)).build())
                    .build(),
            )
        }
        return Futures.immediateFuture(
            TileBuilders.Tile.Builder()
                .setResourcesVersion(RES_VERSION)
                .setFreshnessIntervalMillis(6 * 60 * 60 * 1000L)
                .setTileTimeline(timeline.build())
                .build(),
        )
    }

    override fun onTileResourcesRequest(requestParams: RequestBuilders.ResourcesRequest): ListenableFuture<ResourceBuilders.Resources> =
        Futures.immediateFuture(ResourceBuilders.Resources.Builder().setVersion(RES_VERSION).build())

    private fun text(s: String, size: Float, color: Int, bold: Boolean = false, lines: Int = 1): LayoutElementBuilders.LayoutElement =
        LayoutElementBuilders.Text.Builder()
            .setText(s)
            .setMaxLines(lines)
            .setFontStyle(
                LayoutElementBuilders.FontStyle.Builder()
                    .setSize(sp(size))
                    .setColor(argb(color))
                    .setWeight(if (bold) LayoutElementBuilders.FONT_WEIGHT_BOLD else LayoutElementBuilders.FONT_WEIGHT_NORMAL)
                    .build(),
            )
            .build()

    private fun space(h: Float) = LayoutElementBuilders.Spacer.Builder().setHeight(dp(h)).build()

    private fun layout(prayer: WidgetData?, puzzle: WidgetData?, at: Long): LayoutElementBuilders.LayoutElement {
        val col = LayoutElementBuilders.Column.Builder()
            .setHorizontalAlignment(LayoutElementBuilders.HORIZONTAL_ALIGN_CENTER)
        val p = prayer?.at(at)
        val z = puzzle?.at(at)
        if (p == null && z == null) {
            col.addContent(text(getString(R.string.app_name), 14f, ACCENT, bold = true))
            col.addContent(space(6f))
            col.addContent(text(getString(R.string.empty_hint), 13f, SUB, lines = 4))
        }
        if (p != null) {
            col.addContent(text(prayer?.title ?: "", 13f, SUB))
            col.addContent(text(p.big, 34f, FG, bold = true))
            col.addContent(text(p.small, 12f, ACCENT, lines = 2))
        }
        if (p != null && z != null) col.addContent(space(8f))
        if (z != null) {
            col.addContent(text(z.big, if (p == null) 30f else 20f, GOLD, bold = true))
            col.addContent(text(z.small, 12f, SUB))
        }
        val open = ModifiersBuilders.Clickable.Builder()
            .setId("open")
            .setOnClick(
                ActionBuilders.LaunchAction.Builder()
                    .setAndroidActivity(
                        ActionBuilders.AndroidActivity.Builder()
                            .setPackageName(packageName)
                            .setClassName(MainActivity::class.java.name)
                            .build(),
                    )
                    .build(),
            )
            .build()
        return LayoutElementBuilders.Box.Builder()
            .setWidth(expand())
            .setHeight(expand())
            .setModifiers(ModifiersBuilders.Modifiers.Builder().setClickable(open).build())
            .addContent(col.build())
            .build()
    }

    companion object {
        const val RES_VERSION = "1"
        const val FG = 0xFFFFFFFF.toInt()
        const val SUB = 0xFFB8C4D6.toInt()
        const val ACCENT = 0xFF4FD1C5.toInt()
        const val GOLD = 0xFFF6E05E.toInt()
    }
}
