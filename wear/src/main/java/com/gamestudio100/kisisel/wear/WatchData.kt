package com.gamestudio100.kisisel.wear

import org.json.JSONObject

/** Çizelgenin bir satırı: [t] anından itibaren gösterilen büyük ve küçük metin. */
data class Line(val t: Long, val big: String, val small: String)

/**
 * Telefondaki widget verisi (kisisel-motoru, "w_prayer" / "w_puzzle" JSON):
 * başlık, etiket ve zamanla değişen satırlar. Metinler telefonda kullanıcının
 * dilinde hazırlanır; saat yalnız gösterir.
 */
data class WidgetData(val title: String, val label: String, val sched: List<Line>) {

    /** [now] anına uyan son satır (yoksa ilk satır). */
    fun at(now: Long): Line? = sched.lastOrNull { it.t <= now } ?: sched.firstOrNull()

    companion object {
        fun parse(json: String?): WidgetData? {
            if (json.isNullOrBlank()) return null
            return try {
                val j = JSONObject(json)
                val a = j.optJSONArray("sched")
                val lines = ArrayList<Line>()
                if (a != null) {
                    for (i in 0 until a.length()) {
                        val e = a.optJSONObject(i) ?: continue
                        lines.add(Line(e.optLong("t", 0), e.optString("big", ""), e.optString("small", "")))
                    }
                }
                lines.sortBy { it.t }
                WidgetData(j.optString("title", ""), j.optString("label", ""), lines)
            } catch (e: Exception) {
                null
            }
        }
    }
}

object WatchData {
    const val PATH = "/kisisel/watch"
    const val DAY = 24L * 60 * 60 * 1000

    /**
     * Karo zaman çizelgesinin değişim anları: [now] ve sonraki [horizon] içinde
     * herhangi bir çizelgenin yeni satıra geçtiği anlar (sıralı, tekrarsız).
     * Saat telefondan veri gelmese de namaz vaktine göre kendiliğinden değişir.
     */
    fun changePoints(items: List<WidgetData?>, now: Long, horizon: Long = 2 * DAY): List<Long> {
        val out = sortedSetOf(now)
        for (w in items) {
            if (w == null) continue
            for (l in w.sched) if (l.t > now && l.t <= now + horizon) out.add(l.t)
        }
        return out.toList()
    }
}
