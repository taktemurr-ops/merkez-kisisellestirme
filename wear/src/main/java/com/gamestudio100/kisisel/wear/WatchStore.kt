package com.gamestudio100.kisisel.wear

import android.content.Context

/** Telefondan gelen son widget verisi (saatte, yalnız bu uygulamanın ayarlarında). */
object WatchStore {
    private const val NAME = "kisisel_watch"

    fun save(c: Context, prayer: String?, puzzle: String?) {
        c.getSharedPreferences(NAME, Context.MODE_PRIVATE).edit()
            .putString("prayer", prayer ?: "")
            .putString("puzzle", puzzle ?: "")
            .apply()
    }

    fun prayer(c: Context): WidgetData? = WidgetData.parse(c.getSharedPreferences(NAME, Context.MODE_PRIVATE).getString("prayer", null))

    fun puzzle(c: Context): WidgetData? = WidgetData.parse(c.getSharedPreferences(NAME, Context.MODE_PRIVATE).getString("puzzle", null))
}
