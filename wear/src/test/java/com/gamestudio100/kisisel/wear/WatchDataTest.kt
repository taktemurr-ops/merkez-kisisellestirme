package com.gamestudio100.kisisel.wear

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class WatchDataTest {
    private val prayer = """
        {"title":"İstanbul","c0":4278918719,"sched":[
          {"t":1000,"big":"12:58","small":"Öğle · Kıble 152°"},
          {"t":5000,"big":"16:01","small":"İkindi · Kıble 152°"},
          {"t":3000,"big":"14:30","small":"Test · Kıble 152°"}
        ]}
    """.trimIndent()

    @Test
    fun parsesAndSortsSchedule() {
        val w = WidgetData.parse(prayer)!!
        assertEquals("İstanbul", w.title)
        assertEquals(listOf(1000L, 3000L, 5000L), w.sched.map { it.t })
    }

    @Test
    fun picksLineForTime() {
        val w = WidgetData.parse(prayer)!!
        assertEquals("12:58", w.at(500)!!.big) // henüz başlamadı: ilk satır
        assertEquals("12:58", w.at(1000)!!.big)
        assertEquals("14:30", w.at(4999)!!.big)
        assertEquals("16:01", w.at(99999)!!.big)
    }

    @Test
    fun badOrEmptyDataIsIgnored() {
        assertNull(WidgetData.parse(null))
        assertNull(WidgetData.parse(""))
        assertNull(WidgetData.parse("{not json"))
        val empty = WidgetData.parse("""{"title":"x"}""")!!
        assertNull(empty.at(0))
    }

    @Test
    fun changePointsMergeBothWidgetsWithinHorizon() {
        val p = WidgetData.parse(prayer)!!
        val z = WidgetData.parse("""{"title":"Bulmaca","sched":[{"t":2000,"big":"3 8 8 1","small":"Seri: 4"},{"t":${WatchData.DAY * 9},"big":"x","small":""}]}""")!!
        assertEquals(listOf(1500L, 2000L, 3000L, 5000L), WatchData.changePoints(listOf(p, z, null), 1500))
        assertEquals(listOf(4000L), WatchData.changePoints(listOf(p), 4000, horizon = 500))
    }
}
