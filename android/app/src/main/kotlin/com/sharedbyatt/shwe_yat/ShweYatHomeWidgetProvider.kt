package com.sharedbyatt.shwe_yat

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar
import kotlin.math.floor
import kotlin.math.roundToInt

class ShweYatHomeWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        // Always recompute today's Myanmar date, Sabbath, and Auspicious badge in pure Kotlin
        // so the widget stays accurate across midnight even if the app hasn't been opened for days.
        val cal = Calendar.getInstance()
        val computed = computeTodayMyanmarDate(
            year = cal.get(Calendar.YEAR),
            month = cal.get(Calendar.MONTH) + 1,
            day = cal.get(Calendar.DAY_OF_MONTH),
        )

        val weatherUpdatedMs =
            (widgetData.all["weather_updated_epoch_ms"] as? Number)?.toLong() ?: 0L
        val weatherAgeMs = System.currentTimeMillis() - weatherUpdatedMs
        val isWeatherStale =
            weatherUpdatedMs <= 0L || weatherAgeMs < 0L || weatherAgeMs > 24L * 60L * 60L * 1000L

        val weatherLine = if (isWeatherStale) {
            "မိုးလေဝသ ကြည့်ရန် နှိပ်ပါ"
        } else {
            widgetData.getString(
                "weather_line",
                "မိုးလေဝသ ကြည့်ရန် နှိပ်ပါ",
            )
        }
        val brand = widgetData.getString("app_brand", "Shwe Yat")

        val launchIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
        )

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_shwe_yat).apply {
                setTextViewText(R.id.widget_mm_year_weekday, computed.yearWeekday)
                setTextViewText(R.id.widget_mm_date, computed.fullDate)
                setTextViewText(R.id.widget_badge, computed.badge)
                setTextViewText(R.id.widget_weather_line, weatherLine)
                setTextViewText(R.id.widget_brand, brand)
                setOnClickPendingIntent(R.id.widget_root, launchIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private data class ComputedWidgetDate(
        val yearWeekday: String,
        val fullDate: String,
        val badge: String,
    )

    private data class WatatInfo(val watat: Int, val fullMoonJdn: Int)
    private data class YearInfo(val yearType: Int, val firstTagu: Int)

    companion object {
        private const val SOLAR_YEAR = 1577917828.0 / 4320000.0
        private const val LUNAR_MONTH = 1577917828.0 / 53433336.0
        private const val MYANMAR_OFFSET = 1954168.050623

        private val WEEKDAYS_MM = arrayOf(
            "စနေနေ့",
            "တနင်္ဂနွေနေ့",
            "တနင်္လာနေ့",
            "အင်္ဂါနေ့",
            "ဗုဒ္ဓဟူးနေ့",
            "ကြာသပတေးနေ့",
            "သောကြာနေ့",
        )

        private val MYANMAR_DIGITS = arrayOf("၀", "၁", "၂", "၃", "၄", "၅", "၆", "၇", "၈", "၉")

        private fun toMyanmarDigits(value: Int): String {
            val sb = StringBuilder()
            for (ch in value.toString()) {
                if (ch in '0'..'9') {
                    sb.append(MYANMAR_DIGITS[ch - '0'])
                } else {
                    sb.append(ch)
                }
            }
            return sb.toString()
        }

        private fun gregorianToJdn(year: Int, month: Int, day: Int): Int {
            val a = (14 - month) / 12
            val y = year + 4800 - a
            val m = month + 12 * a - 3
            return day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
        }

        private fun checkWatat(my: Int): WatatInfo {
            val ei: Double
            val wo: Double
            val nm: Int
            when {
                my >= 1312 -> {
                    ei = 3.0; wo = -0.5; nm = 8
                }
                my >= 1217 -> {
                    ei = 2.0; wo = -1.0; nm = 4
                }
                else -> {
                    ei = 1.3; wo = -0.85; nm = -1
                }
            }
            val ta = (SOLAR_YEAR / 12.0 - LUNAR_MONTH) * (12 - nm)
            var ed = (SOLAR_YEAR * (my + 3739)) % LUNAR_MONTH
            if (ed < ta) ed += LUNAR_MONTH

            var fm = (SOLAR_YEAR * my + MYANMAR_OFFSET - ed + 4.5 * LUNAR_MONTH + wo).roundToInt()
            var watat = 0
            if (ei >= 2.0) {
                val tw = LUNAR_MONTH - (SOLAR_YEAR / 12.0 - LUNAR_MONTH) * nm
                if (ed >= tw) watat = 1
            } else {
                var w = (my * 7 + 2) % 19
                if (w < 0) w += 19
                watat = w / 12
            }

            if (my == 1344 || my == 1345 || my == 1263 || my == 1264) {
                watat = watat xor 1
            }
            when (my) {
                1377, 1234 -> fm += 1
                1261 -> fm -= 1
            }
            return WatatInfo(watat = watat, fullMoonJdn = fm)
        }

        private fun checkMyanmarYear(my: Int): YearInfo {
            var yd = 0
            val y2 = checkWatat(my)
            var myt = y2.watat
            var y1: WatatInfo
            do {
                yd++
                y1 = checkWatat(my - yd)
            } while (y1.watat == 0 && yd < 3)

            if (myt > 0) {
                val nd = (y2.fullMoonJdn - y1.fullMoonJdn) % 354
                myt = (nd / 31) + 1
            }
            val firstTagu = y1.fullMoonJdn + 354 * yd - 102
            return YearInfo(yearType = myt, firstTagu = firstTagu)
        }

        private fun monthNameMm(mm: Int, isWatat: Boolean): String = when (mm) {
            0 -> "ပထမဝါဆို"
            1 -> "တန်ခူး"
            2 -> "ကဆုန်"
            3 -> "နယုန်"
            4 -> if (isWatat) "ဒုတိယဝါဆို" else "ဝါဆို"
            5 -> "ဝါခေါင်"
            6 -> "တော်သလင်း"
            7 -> "သီတင်းကျွတ်"
            8 -> "တန်ဆောင်မုန်း"
            9 -> "နတ်တော်"
            10 -> "ပြာသို"
            11 -> "တပို့တွဲ"
            12 -> "တပေါင်း"
            13 -> "နှောင်းတန်ခူး"
            14 -> "နှောင်းကဆုန်"
            else -> "တန်ခူး"
        }

        private fun computeTodayMyanmarDate(year: Int, month: Int, day: Int): ComputedWidgetDate {
            val jdn = gregorianToJdn(year, month, day)
            val my = floor((jdn - 0.5 - MYANMAR_OFFSET) / SOLAR_YEAR).toInt()
            val yearInfo = checkMyanmarYear(my)

            var dd = jdn - yearInfo.firstTagu + 1
            val b = yearInfo.yearType / 2
            val c = if (yearInfo.yearType == 0) 1 else 0
            val myl = 354 + (1 - c) * 30 + b
            val mmy = floor((dd - 1).toDouble() / myl.toDouble()).toInt()
            dd -= mmy * myl

            val a = floor((dd + 423) / 512.0).toInt()
            var mm = floor((dd - b * a + c * a * 30 + 29.26) / 29.544).toInt()
            val e = floor((mm + 12) / 16.0).toInt()
            val f = floor((mm + 11) / 16.0).toInt()
            val md = dd - floor(29.544 * mm - 29.26).toInt() - b * e + c * f * 30
            mm += f * 3 - e * 4 + 12 * mmy

            var mml = 30 - (mm % 2)
            if (mm == 3) mml += b

            val mp = ((md + 1) / 16) + (md / 16) + (md / mml)
            val fd = md - 15 * (md / 16)
            val wd = (jdn + 2) % 7

            val isSabbath = md == 8 || md == 15 || md == 23 || md == mml
            val m1 = ((mm % 4) + 4) % 4
            val wd1 = (m1 / 2) + 4
            val wd2 = ((1 - (m1 / 2)) + (m1 % 2)) * (1 + 2 * (m1 % 2))
            val isYatyaza = (wd == wd1) || (wd == wd2)
            val wda = intArrayOf(1, 3, 3, 0, 2, 1, 2)
            val pyathada = when {
                m1 == wda[wd] -> 1
                m1 == 0 && wd == 4 -> 2
                else -> 0
            }

            val monthName = monthNameMm(mm, yearInfo.yearType > 0)
            val fullDate = when (mp) {
                0 -> "${monthName}လဆန်း ${toMyanmarDigits(fd)} ရက်"
                1 -> "${monthName}လပြည့်နေ့"
                2 -> "${monthName}လပြည့်ကျော် ${toMyanmarDigits(fd)} ရက်"
                else -> "${monthName}လကွယ်နေ့"
            }

            val badge = when {
                isSabbath -> "ဥပုသ်နေ့"
                isYatyaza -> "ရက်ရာဇာ"
                pyathada == 1 -> "ပြဿဒါး"
                pyathada == 2 -> "မွန်းလွဲပြဿဒါး"
                else -> "သာမန်ရက်"
            }

            val yearWeekday = "${toMyanmarDigits(my)} ခုနှစ် • ${WEEKDAYS_MM[wd]}"
            return ComputedWidgetDate(
                yearWeekday = yearWeekday,
                fullDate = fullDate,
                badge = badge,
            )
        }
    }
}
